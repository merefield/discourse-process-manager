# frozen_string_literal: true

module ProcessManager
  class AiActions
    JEV_MODEL = "jev-latest"
    OPENAI_DECISIONS_MODEL = "gpt-6-luna"
    QUESTION_NAME = "workflow_option"
    SELECTION_INSTRUCTION =
      "Choose the best available workflow option according to the step prompt."

    def transition_all
      ProcessState
        .joins(:process_step)
        .merge(ProcessStep.where(ai_enabled: true))
        .includes(
          topic: :first_post,
          process: :process_steps,
          process_step: {
            process_step_options: :process_option,
          },
        )
        .find_each { |process_state| ai_transition(process_state) }
    end

    def ai_transition(process_state)
      step = process_state.process_step
      topic = process_state.topic
      return unless step&.ai_enabled? && step.ai_prompt.present? && topic&.first_post

      options = transition_options(process_state, step)
      return if options.empty?

      if options.one?
        choice = options.keys.first
      else
        prompt =
          step
            .ai_prompt
            .gsub(/\{\{(options|topic)\}\}/) do
              Regexp.last_match(1) == "options" ? options.keys.join(", ") : topic.first_post.raw
            end
        choice = select_option(prompt, options)
      end

      return unless choice

      Transition.new.transition(nil, topic, choice, expected_step_id: step.id)
    end

    private

    def transition_options(process_state, step)
      target_ids = process_state.process.process_steps.map(&:id).to_set
      target_ids.delete(step.id)

      step
        .process_step_options
        .index_by { |step_option| step_option.process_option&.slug }
        .sort_by { |_, step_option| [step_option.position || Float::INFINITY, step_option.id] }
        .filter_map do |slug, step_option|
          next if slug.blank? || target_ids.exclude?(step_option.target_process_step_id)

          [slug, step_option.process_option.name]
        end
        .to_h
    end

    def select_option(prompt, options)
      model = SiteSetting.process_manager_ai_model
      system_prompt = SiteSetting.process_manager_ai_prompt_system
      instructions = [system_prompt.presence, SELECTION_INSTRUCTION].compact.join("\n\n")
      choice =
        case model
        when JEV_MODEL
          jev_choice(prompt, instructions, options)
        when OPENAI_DECISIONS_MODEL
          openai_decision(prompt, instructions, options)
        else
          chat_choice(model, prompt, instructions, options.keys)
        end

      return choice if options.key?(choice)

      Rails.logger.warn("Process Manager AI model #{model} did not return a valid workflow option")
      nil
    rescue Faraday::Error, JSON::ParserError, TypeError
      Rails.logger.warn("Process Manager AI model #{model} could not select a workflow option")
      nil
    end

    def jev_choice(prompt, instructions, options)
      response =
        post_json(
          "https://api.typesafe.ai/v1/systemone",
          SiteSetting.process_manager_typesafe_api_key,
          model: JEV_MODEL,
          state: prompt,
          questions: {
            QUESTION_NAME => {
              type: "choice",
              instructions:,
              criteria: options,
            },
          },
        )

      response&.dig("answers", QUESTION_NAME, "choice")
    end

    def openai_decision(prompt, instructions, options)
      response =
        post_json(
          "https://api.openai.com/v1/decisions",
          SiteSetting.process_manager_openai_api_key,
          model: OPENAI_DECISIONS_MODEL,
          input: prompt,
          questions: [
            {
              name: QUESTION_NAME,
              type: "choice",
              instructions:,
              choices: options.map { |slug, name| { value: slug, description: name } },
            },
          ],
        )

      response&.dig("answers", 0, "choice")
    end

    def chat_choice(model, prompt, instructions, options)
      function = {
        name: QUESTION_NAME,
        description: "Select the workflow option to apply.",
        strict: true,
        parameters: {
          type: "object",
          properties: {
            option: {
              type: "string",
              enum: options,
            },
          },
          required: ["option"],
          additionalProperties: false,
        },
      }

      response =
        post_json(
          "https://api.openai.com/v1/chat/completions",
          SiteSetting.process_manager_openai_api_key,
          model:,
          messages: [{ role: "system", content: instructions }, { role: "user", content: prompt }],
          tools: [{ type: "function", function: }],
          tool_choice: {
            type: "function",
            function: {
              name: QUESTION_NAME,
            },
          },
          parallel_tool_calls: false,
          temperature: 0,
        )

      arguments = response&.dig("choices", 0, "message", "tool_calls", 0, "function", "arguments")
      result = JSON.parse(arguments) if arguments.is_a?(String)
      result["option"] if result.is_a?(Hash)
    end

    def post_json(url, api_key, payload)
      return if api_key.blank?

      response =
        Faraday.post(url) do |request|
          request.headers["Authorization"] = "Bearer #{api_key}"
          request.headers["Content-Type"] = "application/json"
          request.options.open_timeout = 5
          request.options.timeout = 30
          request.body = payload.to_json
        end

      body = JSON.parse(response.body) if response.success?
      body if body.is_a?(Hash)
    end
  end
end

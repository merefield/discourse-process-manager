# frozen_string_literal: true

module ProcessManager
  class AiActions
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
      return unless step&.ai_enabled? && topic

      options = transition_options(process_state, step)
      return if options.empty?

      if options.one?
        choice = options.keys.first
      else
        first_post = topic.first_post
        return unless step.ai_prompt.present? && first_post

        prompt =
          step
            .ai_prompt
            .gsub(/\{\{(options|topic)\}\}/) do
              Regexp.last_match(1) == "options" ? options.keys.join(", ") : first_post.raw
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
      system_prompt = SiteSetting.process_manager_ai_prompt_system
      instructions = [system_prompt.presence, SELECTION_INSTRUCTION].compact.join("\n\n")
      model_type = SiteSetting.process_manager_ai_model_type
      provider =
        if model_type == "language_model"
          SiteSetting.process_manager_ai_language_model_provider
        else
          SiteSetting.process_manager_ai_decision_model_provider
        end

      choice =
        case [model_type, provider]
        when %w[language_model OpenAI]
          model = SiteSetting.process_manager_ai_openai_language_model
          openai_language_choice(model, prompt, instructions, options.keys)
        when %w[decision_model OpenAI]
          model = SiteSetting.process_manager_ai_openai_decision_model
          openai_decision(model, prompt, instructions, options)
        when %w[decision_model TypeSafe]
          model = SiteSetting.process_manager_ai_typesafe_decision_model
          typesafe_decision(model, prompt, instructions, options)
        end

      return choice if options.key?(choice)

      Rails.logger.warn("Process Manager AI model #{model} did not return a valid workflow option")
      nil
    rescue Faraday::Error, JSON::ParserError, TypeError
      Rails.logger.warn("Process Manager AI model #{model} could not select a workflow option")
      nil
    end

    def typesafe_decision(model, prompt, instructions, options)
      response =
        post_json(
          "https://api.typesafe.ai/v1/systemone",
          SiteSetting.process_manager_typesafe_api_key,
          model:,
          state: prompt,
          questions: {
            QUESTION_NAME => {
              type: "choice",
              instructions:,
              criteria: options,
            },
          },
        )

      answer = response&.dig("answers", QUESTION_NAME)
      answer["choice"] if answer.is_a?(Hash) && answer["type"] == "choice"
    end

    def openai_decision(model, prompt, instructions, options)
      response =
        post_json(
          "https://api.openai.com/v1/decisions",
          SiteSetting.process_manager_openai_api_key,
          model:,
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

      answer = response&.dig("answers", 0)
      if answer.is_a?(Hash) && answer["type"] == "choice" && answer["name"] == QUESTION_NAME
        answer["choice"]
      end
    end

    def openai_language_choice(model, prompt, instructions, options)
      response =
        post_json(
          "https://api.openai.com/v1/responses",
          SiteSetting.process_manager_openai_api_key,
          model:,
          instructions:,
          input: prompt,
          store: false,
          timeout: 120,
          text: {
            format: {
              type: "json_schema",
              name: QUESTION_NAME,
              strict: true,
              schema: option_schema(options),
            },
          },
        )

      return unless response&.dig("status") == "completed"

      output = response["output"]
      return unless output.is_a?(Array)

      message = output.grep(Hash).find { |item| item["type"] == "message" }
      content = message&.dig("content")
      return unless content.is_a?(Array)

      content = content.grep(Hash)
      return if content.any? { |item| item["type"] == "refusal" }

      text = content.find { |item| item["type"] == "output_text" }&.dig("text")
      result = JSON.parse(text) if text.is_a?(String)
      result["option"] if result.is_a?(Hash)
    end

    def option_schema(options)
      {
        type: "object",
        properties: {
          option: {
            type: "string",
            enum: options,
          },
        },
        required: ["option"],
        additionalProperties: false,
      }
    end

    def post_json(url, api_key, timeout: 30, **payload)
      return if api_key.blank?

      response =
        Faraday.post(url) do |request|
          request.headers["Authorization"] = "Bearer #{api_key}"
          request.headers["Content-Type"] = "application/json"
          request.options.open_timeout = 5
          request.options.timeout = timeout
          request.body = payload.to_json
        end

      body = JSON.parse(response.body) if response.success?
      body if body.is_a?(Hash)
    end
  end
end

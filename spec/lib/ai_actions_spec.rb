# frozen_string_literal: true

require_relative "../plugin_helper"

describe ProcessManager::AiActions do
  fab!(:process)
  fab!(:start_step) do
    Fabricate(
      :process_step,
      process_id: process.id,
      position: 1,
      ai_enabled: true,
      ai_prompt: "Choose from {{options}}. Topic: {{topic}}",
    )
  end
  fab!(:accept_step) { Fabricate(:process_step, process_id: process.id, position: 2) }
  fab!(:reject_step) { Fabricate(:process_step, process_id: process.id, position: 3) }
  fab!(:topic) { Fabricate(:topic, category_id: start_step.category_id) }
  fab!(:first_post) { Fabricate(:post, topic:, raw: "The food was excellent.") }
  fab!(:process_state) do
    Fabricate(
      :process_state,
      process_id: process.id,
      topic_id: topic.id,
      process_step_id: start_step.id,
    )
  end
  fab!(:accept_option) { Fabricate(:process_option, name: "Accept", slug: "accept") }
  fab!(:reject_option) { Fabricate(:process_option, name: "Reject", slug: "reject") }

  fab!(:accept_path) do
    Fabricate(
      :process_step_option,
      process_step_id: start_step.id,
      process_option_id: accept_option.id,
      target_process_step_id: accept_step.id,
      position: 1,
    )
  end

  fab!(:reject_path) do
    Fabricate(
      :process_step_option,
      process_step_id: start_step.id,
      process_option_id: reject_option.id,
      target_process_step_id: reject_step.id,
      position: 2,
    )
  end

  let(:prompt) { "Choose from accept, reject. Topic: #{first_post.raw}" }
  let(:openai_decisions_url) { "https://api.openai.com/v1/decisions" }
  let(:jev_url) { "https://api.typesafe.ai/v1/systemone" }

  before do
    SiteSetting.process_manager_openai_api_key = "test-openai-key"
    SiteSetting.process_manager_typesafe_api_key = "test-typesafe-key"
    SiteSetting.process_manager_ai_prompt_system = "Evaluate the food."
  end

  describe "#transition_all" do
    def use_decision_provider(provider)
      SiteSetting.process_manager_ai_model_type = "decision_model"
      SiteSetting.process_manager_ai_decision_model_provider = provider
    end

    it "uses a structured response for a current OpenAI language model" do
      SiteSetting.process_manager_ai_openai_language_model = "gpt-6.2-sol"

      request =
        stub_request(:post, "https://api.openai.com/v1/responses").with(
          headers: {
            "Authorization" => "Bearer test-openai-key",
          },
          body: {
            model: "gpt-6.2-sol",
            instructions:
              "Evaluate the food.\n\nChoose the best available workflow option according to the step prompt.",
            input: prompt,
            store: false,
            text: {
              format: {
                type: "json_schema",
                name: "workflow_option",
                strict: true,
                schema: {
                  type: "object",
                  properties: {
                    option: {
                      type: "string",
                      enum: %w[accept reject],
                    },
                  },
                  required: ["option"],
                  additionalProperties: false,
                },
              },
            },
          },
        ).to_return(
          body: {
            status: "completed",
            output: [
              { type: "reasoning" },
              { type: "message", content: [{ type: "output_text", text: '{"option":"reject"}' }] },
            ],
          }.to_json,
        )

      described_class.new.transition_all

      expect(request).to have_been_requested.once
      expect(process_state.reload.process_step).to eq(reject_step)
    end

    it "uses Jev's selected option even when confidence is low" do
      use_decision_provider("TypeSafe")

      request =
        stub_request(:post, jev_url).with(
          headers: {
            "Authorization" => "Bearer test-typesafe-key",
          },
          body: {
            model: "jev-latest",
            state: prompt,
            questions: {
              workflow_option: {
                type: "choice",
                instructions:
                  "Evaluate the food.\n\nChoose the best available workflow option according to the step prompt.",
                criteria: {
                  accept: "Accept",
                  reject: "Reject",
                },
              },
            },
          },
        ).to_return(
          body: {
            answers: {
              workflow_option: {
                type: "choice",
                choice: "accept",
                confidence: 0.01,
              },
            },
          }.to_json,
        )

      described_class.new.transition_all

      expect(request).to have_been_requested.once
      expect(process_state.reload.process_step).to eq(accept_step)
    end

    it "uses OpenAI Decisions to choose between valid paths only" do
      use_decision_provider("OpenAI")
      Fabricate(
        :process_step_option,
        process_step_id: start_step.id,
        target_process_step_id: start_step.id,
      )
      Fabricate(:process_step_option, process_step_id: start_step.id, target_process_step_id: nil)

      request =
        stub_request(:post, openai_decisions_url).with(
          headers: {
            "Authorization" => "Bearer test-openai-key",
          },
          body: {
            model: "gpt-6-luna",
            input: prompt,
            questions: [
              {
                name: "workflow_option",
                type: "choice",
                instructions:
                  "Evaluate the food.\n\nChoose the best available workflow option according to the step prompt.",
                choices: [
                  { value: "accept", description: "Accept" },
                  { value: "reject", description: "Reject" },
                ],
              },
            ],
          },
        ).to_return(
          body: {
            answers: [
              { type: "choice", name: "workflow_option", choice: "reject", confidence: 0.01 },
            ],
          }.to_json,
        )

      described_class.new.transition_all

      expect(request).to have_been_requested.once
      expect(process_state.reload.process_step).to eq(reject_step)
    end

    it "takes the only valid path without a prompt or a first post" do
      use_decision_provider("OpenAI")
      start_step.update!(ai_prompt: "")
      reject_path.update!(target_process_step_id: start_step.id)
      topic_without_post = Fabricate(:topic, category_id: start_step.category_id)
      process_state.update!(topic_id: topic_without_post.id)

      described_class.new.transition_all

      expect(process_state.reload.process_step).to eq(accept_step)
      expect(a_request(:post, openai_decisions_url)).not_to have_been_made
    end

    it "requires a prompt to choose between multiple paths" do
      use_decision_provider("OpenAI")
      start_step.update!(ai_prompt: "")

      expect { described_class.new.transition_all }.not_to change {
        process_state.reload.process_step_id
      }
      expect(a_request(:post, openai_decisions_url)).not_to have_been_made
    end

    it "rejects a response that names an option outside the workflow" do
      use_decision_provider("TypeSafe")
      stub_request(:post, jev_url).to_return(
        body: {
          answers: {
            workflow_option: {
              type: "choice",
              choice: "unconfigured-option",
            },
          },
        }.to_json,
      )

      expect { described_class.new.transition_all }.not_to change {
        process_state.reload.process_step_id
      }
    end

    it "keeps processing other topics after a provider error" do
      use_decision_provider("OpenAI")
      next_topic = Fabricate(:topic, category_id: start_step.category_id)
      Fabricate(:post, topic: next_topic)
      next_state =
        Fabricate(
          :process_state,
          topic_id: next_topic.id,
          process_id: process.id,
          process_step_id: start_step.id,
        )
      stub_request(:post, openai_decisions_url).to_return(
        { status: 503 },
        { body: { answers: [{ type: "choice", choice: "accept" }] }.to_json },
      )

      described_class.new.transition_all

      expect([process_state.reload.process_step, next_state.reload.process_step]).to eq(
        [start_step, accept_step],
      )
    end

    it "ignores a decision for a step the topic already left" do
      use_decision_provider("TypeSafe")
      Fabricate(
        :process_step_option,
        process_step_id: reject_step.id,
        process_option_id: accept_option.id,
        target_process_step_id: accept_step.id,
      )
      stub_request(:post, jev_url).to_return do
        ProcessManager::Transition.new.transition(nil, topic, reject_option.slug)
        { body: { answers: { workflow_option: { type: "choice", choice: "accept" } } }.to_json }
      end

      described_class.new.transition_all

      expect(process_state.reload.process_step).to eq(reject_step)
    end
  end
end

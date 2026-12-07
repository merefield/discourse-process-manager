import ProcessStepOptionListEditor from "../../../../../../components/process-step-option-list-editor.gjs";

export default <template>
  <ProcessStepOptionListEditor
    @currentProcessStepOption={{@controller.model}}
    @processOptions={{@controller.processOptions}}
    @processStep={{@controller.model.processStep}}
    @processSteps={{@controller.processSteps}}
  />
</template>

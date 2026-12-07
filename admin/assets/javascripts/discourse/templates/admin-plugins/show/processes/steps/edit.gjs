import ProcessStepListEditor from "../../../../../components/process-step-list-editor.gjs";

export default <template>
  <ProcessStepListEditor
    @currentProcessStep={{@controller.model}}
    @process={{@controller.model.process}}
    @processSteps={{@controller.processSteps}}
  />
</template>

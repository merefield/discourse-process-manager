import ProcessListEditor from "../../../../components/process-list-editor.gjs";

export default <template>
  <ProcessListEditor
    @currentProcess={{@controller.model}}
    @processes={{@controller.allProcesses}}
  />
</template>

import ProcessNameLink from "./process-name-link.gjs";

const ProcessNameTopicListColumn = <template>
  <td class="process-name">
    <ProcessNameLink
      @label={{@topic.process_name}}
      @process_name={{@topic.process_name}}
      @topic_id={{@topic.id}}
    />
  </td>
</template>;

export default ProcessNameTopicListColumn;

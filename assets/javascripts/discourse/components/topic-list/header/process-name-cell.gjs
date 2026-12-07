import SortableColumn from "discourse/components/topic-list/header/sortable-column";

const ProcessNameCell = <template>
  <SortableColumn
    @activeOrder={{@activeOrder}}
    @ascending={{@ascending}}
    @changeSort={{@changeSort}}
    @name="process-name"
    @number="false"
    @order="process-name"
    @sortable={{@sortable}}
  />
</template>;

export default ProcessNameCell;

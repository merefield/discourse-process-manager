import SortableColumn from "discourse/components/topic-list/header/sortable-column";
import { addDiscoveryQueryParam } from "discourse/controllers/discovery/list";
import { withPluginApi } from "discourse/lib/plugin-api";
import { i18n } from "discourse-i18n";
import ProcessNameLink from "./../components/process-name-link.gjs";

const PROCESS_LIST_ROUTES = ["discovery.processes", "discovery.processCharts"];

const processNameHeader = <template>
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

const processNameCell = <template>
  <td class="process-name">
    <ProcessNameLink
      @label={{@topic.process_name}}
      @process_name={{@topic.process_name}}
      @topic_id={{@topic.id}}
    />
  </td>
</template>;

const processStepPositionHeader = <template>
  <SortableColumn
    @activeOrder={{@activeOrder}}
    @ascending={{@ascending}}
    @changeSort={{@changeSort}}
    @name="process-step-position"
    @number="true"
    @order="process-step-position"
    @sortable={{@sortable}}
  />
</template>;

const processStepPositionCell = <template>
  <td class="process-step-position">
    <ProcessNameLink
      @label={{@topic.process_step_position}}
      @process_name={{@topic.process_name}}
      @topic_id={{@topic.id}}
    />
  </td>
</template>;

const processStepNameHeader = <template>
  <SortableColumn
    @activeOrder={{@activeOrder}}
    @ascending={{@ascending}}
    @changeSort={{@changeSort}}
    @name="process-step-name"
    @number="false"
    @order="process-step-name"
    @sortable={{@sortable}}
  />
</template>;

const processStepNameCell = <template>
  <td class="process-step-name">
    <ProcessNameLink
      @label={{@topic.process_step_name}}
      @process_name={{@topic.process_name}}
      @topic_id={{@topic.id}}
    />
  </td>
</template>;

const processOverdueHeader = <template>
  <th class="topic-list-data process-overdue-column">
    {{i18n "process-overdue"}}
  </th>
</template>;

const processOverdueCell = <template>
  <td class="process-overdue">
    {{#if @topic.process_overdue}}
      <span class="process-overdue-indicator">{{i18n
          "process_manager.overdue_indicator"
        }}</span>
    {{/if}}
  </td>
</template>;

export default {
  name: "discourse-process-manager-initializer",

  initialize(container) {
    const router = container.lookup("service:router");

    addDiscoveryQueryParam("my_categories", {
      replace: true,
      refreshModel: true,
    });
    addDiscoveryQueryParam("overdue_days", {
      replace: true,
      refreshModel: true,
    });
    addDiscoveryQueryParam("overdue", {
      replace: true,
      refreshModel: true,
    });
    addDiscoveryQueryParam("process_step_position", {
      replace: true,
      refreshModel: true,
    });
    addDiscoveryQueryParam("process_view", {
      replace: true,
      refreshModel: false,
    });
    addDiscoveryQueryParam("chart_weeks", {
      replace: true,
      refreshModel: false,
    });

    withPluginApi((api) => {
      api.addStorePluralization("process", "processes");

      api.addAdminPluginConfigurationNav("discourse-process-manager", [
        {
          label: "admin.process_manager.processes.title",
          route: "adminPlugins.show.processes",
        },
      ]);

      api.addNavigationBarItem({
        name: "processes",
        href: "/processes",
      });

      api.registerValueTransformer("topic-list-item-class", ({ value }) => {
        if (PROCESS_LIST_ROUTES.includes(router.currentRouteName)) {
          value.push("process-list");
        }
        return value;
      });

      api.registerValueTransformer(
        "topic-list-columns",
        ({ value: columns }) => {
          if (PROCESS_LIST_ROUTES.includes(router.currentRouteName)) {
            columns.add("process-name", {
              header: processNameHeader,
              item: processNameCell,
              after: "activity",
            });
          }
          return columns;
        }
      );

      api.registerValueTransformer(
        "topic-list-columns",
        ({ value: columns }) => {
          if (PROCESS_LIST_ROUTES.includes(router.currentRouteName)) {
            columns.add("process-step-position", {
              header: processStepPositionHeader,
              item: processStepPositionCell,
              after: "process-name",
            });
          }
          return columns;
        }
      );

      api.registerValueTransformer(
        "topic-list-columns",
        ({ value: columns }) => {
          if (PROCESS_LIST_ROUTES.includes(router.currentRouteName)) {
            columns.add("process-step-name", {
              header: processStepNameHeader,
              item: processStepNameCell,
              after: "process-step-position",
            });
          }
          return columns;
        }
      );

      api.registerValueTransformer(
        "topic-list-columns",
        ({ value: columns }) => {
          if (PROCESS_LIST_ROUTES.includes(router.currentRouteName)) {
            columns.add("process-overdue", {
              header: processOverdueHeader,
              item: processOverdueCell,
              after: "process-step-name",
            });
          }
          return columns;
        }
      );

      api.addPostSmallActionIcon("process_transition", "right-left");
      // TODO(11-2026): Remove this legacy action code after Workflow-era posts have aged out.
      api.addPostSmallActionIcon("workflow_transition", "right-left");
    });
  },
};

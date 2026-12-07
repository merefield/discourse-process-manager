import DPageSubheader from "discourse/ui-kit/d-page-subheader";
import { i18n } from "discourse-i18n";
import ProcessListEditor from "../../../../components/process-list-editor.gjs";

export default <template>
  <div class="discourse-process-manager admin-detail">
    <DPageSubheader
      @descriptionLabel={{i18n "admin.process_manager.processes.instructions"}}
      @titleLabel={{i18n "admin.process_manager.processes.title"}}
    >
      <:actions as |actions|>
        <actions.Primary
          class="admin-processes-new"
          @icon="plus"
          @label="admin.process_manager.processes.new"
          @route="adminPlugins.show.processes.new"
          @routeModels="discourse-process-manager"
          @title="admin.process_manager.processes.new"
        />
      </:actions>
    </DPageSubheader>

    <div class="processes-list">
      {{#if @controller.model.content.length}}
        <ProcessListEditor @processes={{@controller.model.content}} />
      {{else}}
        {{i18n "admin.process_manager.processes.none"}}
      {{/if}}
    </div>
  </div>
</template>

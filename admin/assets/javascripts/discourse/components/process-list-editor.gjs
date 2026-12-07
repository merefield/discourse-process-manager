import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DBreadcrumbsItem from "discourse/ui-kit/d-breadcrumbs-item";
import DToggleSwitch from "discourse/ui-kit/d-toggle-switch";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { i18n } from "discourse-i18n";
import ProcessEditor from "./process-editor.gjs";

export default class ProcessListEditor extends Component {
  @service adminPluginNavManager;

  @action
  async toggleEnabled(process) {
    const oldValue = process.enabled;
    const newValue = !oldValue;

    try {
      process.set("enabled", newValue);
      await process.save();
    } catch (err) {
      process.set("enabled", oldValue);
      popupAjaxError(err);
    }
  }

  <template>
    <DBreadcrumbsItem
      @label={{i18n "admin.process_manager.processes.short_title"}}
      @path="/admin/plugins/{{this.adminPluginNavManager.currentPlugin.name}}/processes"
    />
    <section class="process-list-editor__current admin-detail pull-left">
      {{#if @currentProcess}}
        <ProcessEditor @process={{@currentProcess}} @processes={{@processes}} />
      {{else}}
        {{#if @processes}}
          <table class="content-list process-list-editor d-admin-table">
            <thead>
              <tr>
                <th>{{i18n "admin.process_manager.processes.enabled"}}</th>
                <th>{{i18n "admin.process_manager.processes.name"}}</th>
                <th>{{i18n "admin.process_manager.processes.description"}}</th>
                <th></th>
              </tr>
            </thead>
            <tbody>
              {{#each @processes as |process|}}
                <tr
                  class={{dConcatClass
                    "process-list__row d-admin-row__content"
                    (if process.priority "priority")
                  }}
                  data-process-id={{process.id}}
                >
                  <td class="d-admin-row__detail">
                    <DToggleSwitch
                      @state={{process.enabled}}
                      {{on "click" (fn this.toggleEnabled process)}}
                    />
                  </td>
                  <td class="d-admin-row__overview">
                    <div class="process-list__name">
                      <strong>
                        {{process.name}}
                      </strong>
                    </div>
                  </td>
                  <td class="d-admin-row__overview">
                    <div class="process-list__description">
                      {{process.description}}
                    </div>
                  </td>
                  <td class="d-admin-row__controls">
                    <LinkTo
                      class="btn btn-text btn-small"
                      @model={{process}}
                      @route="adminPlugins.show.processes.edit"
                    >{{i18n "admin.process_manager.processes.edit"}}
                    </LinkTo>
                  </td>
                </tr>
              {{/each}}
            </tbody>
          </table>
        {{else}}
          <div class="process-list-editor__empty empty-state">
            <p>{{i18n "admin.process_manager.processes.none"}}</p>
            <LinkTo
              class="btn btn-primary process-list-editor__empty-new-button"
              @route="adminPlugins.show.processes.new"
            >
              {{i18n "admin.process_manager.processes.new"}}
            </LinkTo>
          </div>
        {{/if}}
      {{/if}}
    </section>
  </template>
}

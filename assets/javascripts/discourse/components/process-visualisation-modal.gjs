import Component from "@glimmer/component";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import ProcessVisualisation from "./process-visualisation.gjs";

export default class ProcessVisualisationModalComponent extends Component {
  get title() {
    return i18n("process_manager.topic_banner.visualisation_title", {
      process_name: this.args.model.process_name,
    });
  }

  <template>
    <DModal
      class="process-visualisation-modal"
      @closeModal={{@closeModal}}
      @title={{this.title}}
    >
      <ProcessVisualisation @model={{@model}} />
    </DModal>
  </template>
}

import DiscourseRoute from "discourse/routes/discourse";

export default class AdminPluginsShowProcessesNew extends DiscourseRoute {
  async model() {
    const record = this.store.createRecord("process");
    return record;
  }
}

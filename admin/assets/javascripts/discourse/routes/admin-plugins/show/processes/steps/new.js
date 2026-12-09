import DiscourseRoute from "discourse/routes/discourse";

export default class AdminPluginsShowProcessesStepsNew extends DiscourseRoute {
  queryParams = {
    category_id: {
      refreshModel: true,
    },
  };

  async model(params) {
    const parentRoute = "adminPlugins.show.processes.steps";
    const processId = Number(this.paramsFor(parentRoute).process_id);
    const process = await this.store.find("process", processId);
    const steps = this.modelFor(parentRoute);
    const lastPosition = steps.reduce(
      (position, step) => Math.max(position, step.position ?? 0),
      0
    );

    const record = this.store.createRecord("process-step", {
      process_id: process.id,
      category_id: params.category_id ? parseInt(params.category_id, 10) : null,
      position: lastPosition + 1,
    });

    record.set("process", process);

    return record;
  }
}

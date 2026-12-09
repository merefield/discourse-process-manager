import DiscourseRoute from "discourse/routes/discourse";

export default class AdminPluginsShowProcessesStepOptionsNew extends DiscourseRoute {
  async model() {
    const parentRoute = "adminPlugins.show.processes.steps.options";
    const stepId = Number(this.paramsFor(parentRoute).step_id);
    const processStep = this.modelFor("adminPlugins.show.processes.steps").find(
      (step) => step.id === stepId
    );
    const stepOptions = this.modelFor(parentRoute);
    const lastPosition = stepOptions.reduce(
      (position, option) => Math.max(position, option.position ?? 0),
      0
    );

    const record = this.store.createRecord("process-step-option", {
      process_step_id: processStep.id,
      position: lastPosition + 1,
    });

    record.set("processStep", processStep);

    return record;
  }

  async setupController(controller, model) {
    super.setupController(controller, model);

    const processOptions = await this.store.findAll("process-option");
    controller.set("processOptions", processOptions.content);
    const processSteps = await this.store.findAll("process-step", {
      process_id: model.processStep.process_id,
    });
    controller.set("processSteps", processSteps.content);
  }
}

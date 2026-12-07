import { LinkTo } from "@ember/routing";
import { or } from "discourse/truth-helpers";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default <template>
  <LinkTo class="btn btn-primary" @models={{@models}} @route={{@route}}>
    {{dIcon "plus"}}
    {{i18n (or @label "admin.customize.new")}}
  </LinkTo>
</template>

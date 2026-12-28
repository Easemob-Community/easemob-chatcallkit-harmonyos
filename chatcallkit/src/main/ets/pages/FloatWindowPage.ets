import { FloatWindowContent } from '../components/FloatingViews';

@ComponentV2
export struct FloatWindowPage {
  build() {
    FloatWindowContent()
  }
}

@Builder
export function FloatWindowPageBuilder() {
  FloatWindowPage()
}

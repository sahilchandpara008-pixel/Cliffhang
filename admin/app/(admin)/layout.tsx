import { Suspense } from "react";

import { Shell } from "@/components/Shell";
import { Spinner } from "@/components/ui";

export default function AdminLayout({ children }: LayoutProps<"/">) {
  return (
    <Suspense fallback={<Spinner />}>
      <Shell>{children}</Shell>
    </Suspense>
  );
}

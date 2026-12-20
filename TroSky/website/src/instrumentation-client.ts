// Next.js calls this hook when the visitor moves to another page on the site
// (a link, Back or Forward). <PageLoading /> uses it to show a skeleton when
// the next page is slow. Nothing is recorded or sent anywhere.
export { navigationStarted as onRouterTransitionStart } from "@/lib/navigation";

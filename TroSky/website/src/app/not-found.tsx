import { ButtonLink } from "@/components/ui/Button";

export default function NotFound() {
  return (
    <div className="mx-auto max-w-300 px-5 pb-32 pt-[calc(var(--nav-h)+80px)] sm:px-8">
      <p className="tabular text-sm font-semibold text-route dark:text-emerald">404</p>
      <h1 className="mt-3 type-h1 text-(--heading)">This page could not be found</h1>
      <p className="mt-5 max-w-[50ch] text-lg leading-8 text-(--muted)">
        The page may have moved, or the link may be incorrect.
      </p>
      <div className="mt-9 flex flex-wrap gap-3">
        <ButtonLink href="/" size="lg">
          Go to the home page
        </ButtonLink>
        <ButtonLink href="/help" size="lg" variant="secondary">
          Help centre
        </ButtonLink>
      </div>
    </div>
  );
}

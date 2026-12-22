"use client";

import { ChevronDown, ChevronRight, Menu, X } from "lucide-react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useId, useRef, useState, type KeyboardEvent } from "react";
import { ButtonLink } from "@/components/ui/Button";
import { cn } from "@/lib/cn";
import { getAppHref, headerLinks, siteMenu, type MenuLink } from "@/lib/site";
import { Logo } from "./Logo";
import { ThemeToggle } from "./ThemeToggle";

/**
 * Sticky header. At the top of the page it is 80 px and transparent; after
 * 24 px of scroll it shrinks to 64 px and becomes frosted glass.
 *
 * Wide screens (1280 px and up) show links to five pages. The "Menu" button
 * opens the site map: on desktop a click-to-open panel with
 * a tab per audience, on phones a full-height sheet (a native modal <dialog>).
 * Both are plain HTML with a little state, no menu library. Without
 * JavaScript the button is replaced by a link to the same site map in the
 * footer.
 */
export function Navbar() {
  const [scrolled, setScrolled] = useState(false);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 24);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  return (
    <header
      data-scrolled={scrolled}
      className={cn(
        "fixed inset-x-0 top-0 z-50 border-b transition-[height,background-color,border-color,box-shadow,backdrop-filter] duration-250 ease-out-soft",
        scrolled
          ? "h-(--nav-h-scrolled) border-(--border) bg-(--nav-glass) shadow-[0_6px_24px_rgb(18_53_91/0.08)] backdrop-blur-[14px] backdrop-saturate-180 supports-[not(backdrop-filter:blur(1px))]:bg-(--bg)"
          : "h-(--nav-h) border-transparent bg-transparent",
      )}
    >
      <a
        href="#main"
        className="absolute left-4 top-2 z-50 -translate-y-20 rounded-full bg-route px-4 py-2 text-sm font-semibold text-white focus:translate-y-0"
      >
        Skip to content
      </a>
      <div className="mx-auto flex h-full max-w-300 items-center gap-2 px-5 sm:px-8">
        <Link href="/" className="mr-auto shrink-0 xl:mr-0">
          <span className="sr-only">Home: </span>
          <span
            className={cn(
              "block origin-left transition-transform duration-250 ease-out-soft",
              scrolled && "scale-[0.85]",
            )}
          >
            <Logo compact={scrolled} />
          </span>
        </Link>

        <HeaderLinks />

        <Link href="/help" className={cn(pill, "hidden md:flex")}>
          Help
        </Link>
        <ThemeToggle />
        <span className="hidden sm:inline-block">
          <ButtonLink href={getAppHref}>Get the app</ButtonLink>
        </span>
        <DesktopMenu />
        <MobileMenu />
        <a href="#site-map" className={cn(pill, "no-js-only flex")}>
          <Menu className="size-5" aria-hidden />
          Menu
        </a>
      </div>
    </header>
  );
}

const pill =
  "h-10 items-center gap-1.5 rounded-full px-3.5 text-[15px] font-medium text-(--heading) transition-colors duration-150 hover:bg-emerald/10";

/** The current page, for aria-current. */
function useIsCurrent() {
  const pathname = usePathname();
  return (href: string) => href === pathname;
}

/** On wide screens, the pages people open most. The menu has every page. */
function HeaderLinks() {
  const isCurrent = useIsCurrent();
  return (
    <nav aria-label="Pages" className="mr-auto ml-3 hidden xl:block">
      <ul className="flex gap-0.5">
        {headerLinks.map((l) => (
          <li key={l.href}>
            <Link
              href={l.href}
              aria-current={isCurrent(l.href) ? "page" : undefined}
              className={cn(pill, "flex aria-[current=page]:bg-emerald/12")}
            >
              {l.label}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/** Up, Down, Home and End move focus between the buttons of a list. */
function moveFocus(e: KeyboardEvent<HTMLElement>) {
  if (!["ArrowDown", "ArrowUp", "Home", "End"].includes(e.key)) return;
  const buttons = [...e.currentTarget.querySelectorAll<HTMLButtonElement>(":scope > li > button")];
  const i = buttons.indexOf(document.activeElement as HTMLButtonElement);
  if (i === -1) return; // focus is on a link inside a section, not on a button
  const last = buttons.length - 1;
  const next =
    e.key === "Home"
      ? 0
      : e.key === "End"
        ? last
        : e.key === "ArrowDown"
          ? (i + 1) % buttons.length
          : i <= 0
            ? last
            : i - 1;
  buttons[next]?.focus();
  e.preventDefault();
}

/* ---- Desktop: a panel under the header, one tab per audience ------------- */

type PanelState = "closed" | "open" | "closing";
const CLOSE_MS = 160; // the menu-out animation (globals.css) is 150 ms

function DesktopMenu() {
  const [state, setState] = useState<PanelState>("closed");
  const [tab, setTab] = useState(siteMenu[0]?.id ?? "");
  const root = useRef<HTMLElement>(null);
  const trigger = useRef<HTMLButtonElement>(null);
  const id = useId();
  const open = state === "open";
  const current = siteMenu.find((t) => t.id === tab) ?? siteMenu[0];

  // While open: Escape closes and returns focus to the button; a press
  // anywhere outside the menu closes it.
  useEffect(() => {
    if (state === "closing") {
      const timer = window.setTimeout(() => setState("closed"), CLOSE_MS);
      return () => window.clearTimeout(timer);
    }
    if (state !== "open") return;
    const onKey = (e: globalThis.KeyboardEvent) => {
      if (e.key !== "Escape") return;
      setState("closing");
      trigger.current?.focus();
    };
    const onPointerDown = (e: PointerEvent) => {
      if (!root.current?.contains(e.target as Node)) setState("closing");
    };
    document.addEventListener("keydown", onKey);
    document.addEventListener("pointerdown", onPointerDown);
    return () => {
      document.removeEventListener("keydown", onKey);
      document.removeEventListener("pointerdown", onPointerDown);
    };
  }, [state]);

  const close = () => setState((s) => (s === "open" ? "closing" : s));

  return (
    <nav
      ref={root}
      aria-label="Main"
      className="js-only hidden lg:block"
      // Tabbing out of the menu closes it. (A click elsewhere is handled above;
      // clicking plain text inside the panel moves focus to nothing and must not.)
      onBlur={(e) => {
        if (e.relatedTarget && !e.currentTarget.contains(e.relatedTarget)) close();
      }}
    >
      <button
        ref={trigger}
        type="button"
        aria-expanded={open}
        aria-controls={open ? `${id}-panel` : undefined}
        onClick={() => setState(open ? "closing" : "open")}
        className={cn(pill, "flex aria-expanded:bg-emerald/10")}
      >
        {open ? <X className="size-5" aria-hidden /> : <Menu className="size-5" aria-hidden />}
        Menu
      </button>

      {state !== "closed" && current && (
        // Full-width panel under the header; the header is its positioning box.
        <div className="absolute inset-x-0 top-full">
          <div
            id={`${id}-panel`}
            data-state={open ? "open" : "closed"}
            inert={!open}
            className="menu-panel border-b border-(--border) bg-(--bg) shadow-[0_24px_48px_rgb(10_26_43/0.14)] dark:bg-(--surface) dark:shadow-[0_24px_48px_rgb(0_0_0/0.45)]"
          >
            <div className="mx-auto grid max-w-300 grid-cols-[240px_1fr] gap-10 px-5 py-8 sm:px-8">
              <ul className="space-y-1 border-r border-(--border) pr-6" onKeyDown={moveFocus}>
                {siteMenu.map((t) => {
                  const selected = t.id === current.id;
                  return (
                    <li key={t.id}>
                      <button
                        type="button"
                        aria-expanded={selected}
                        aria-controls={selected ? `${id}-tab` : undefined}
                        onClick={() => setTab(t.id)}
                        className="group flex w-full items-center justify-between rounded-xl px-4 py-3 text-left text-lg font-semibold text-(--heading) transition-colors duration-150 hover:bg-emerald/10 aria-expanded:bg-emerald/12 aria-expanded:text-route-dark dark:aria-expanded:text-white"
                      >
                        {t.title}
                        <ChevronRight
                          aria-hidden
                          className="size-4 opacity-0 transition-opacity duration-150 group-aria-expanded:opacity-100"
                        />
                      </button>
                    </li>
                  );
                })}
              </ul>
              <div id={`${id}-tab`} className="min-h-55">
                <p className="max-w-[52ch] text-[15px] text-(--muted)">{current.intro}</p>
                <ul className="mt-5 grid grid-cols-2 gap-2">
                  {current.links.map((link) => (
                    <li key={link.href}>
                      <MenuCard link={link} onSelect={close} />
                    </li>
                  ))}
                </ul>
              </div>
            </div>
          </div>
        </div>
      )}
    </nav>
  );
}

function MenuCard({ link, onSelect }: { link: MenuLink; onSelect: () => void }) {
  const isCurrent = useIsCurrent();
  return (
    <Link
      href={link.href}
      onClick={onSelect}
      aria-current={isCurrent(link.href) ? "page" : undefined}
      className="group/item flex gap-3 rounded-2xl p-3 transition-colors duration-150 hover:bg-emerald/10 focus-visible:bg-emerald/10"
    >
      <span className="grid size-10 shrink-0 place-items-center rounded-xl bg-emerald/12 text-route transition-transform duration-150 group-hover/item:-translate-y-0.5 dark:text-emerald">
        <link.icon className="size-5" strokeWidth={1.75} aria-hidden />
      </span>
      <span>
        <span className="block text-[15px] font-semibold text-(--heading)">{link.title}</span>
        <span className="mt-0.5 block text-sm text-(--muted)">{link.description}</span>
      </span>
    </Link>
  );
}

/* ---- Phones: a sheet from the right, as a native modal <dialog> ----------
   showModal() keeps focus inside, makes the page behind it inert, closes on
   Escape and returns focus to the button. A click on the backdrop closes it,
   and the page behind does not scroll (globals.css, .menu-sheet). */

function MobileMenu() {
  const [open, setOpen] = useState(false);
  const [section, setSection] = useState<string | null>(null);
  const dialog = useRef<HTMLDialogElement>(null);
  const trigger = useRef<HTMLButtonElement>(null);
  const isCurrent = useIsCurrent();
  const id = useId();

  // The sheet's contents render only while open; show it once they exist, so
  // focus lands on its first control.
  useEffect(() => {
    const d = dialog.current;
    if (open && d && !d.open) d.showModal();
  }, [open]);

  const close = () => dialog.current?.close();

  return (
    <>
      <button
        ref={trigger}
        type="button"
        aria-haspopup="dialog"
        aria-expanded={open}
        aria-controls={open ? `${id}-sheet` : undefined}
        onClick={() => {
          setSection(null);
          setOpen(true);
        }}
        className={cn(pill, "js-only flex lg:hidden")}
      >
        <Menu className="size-5" aria-hidden />
        Menu
      </button>
      <dialog
        ref={dialog}
        id={`${id}-sheet`}
        aria-label="Menu"
        onClose={() => {
          setOpen(false);
          trigger.current?.focus({ preventScroll: true });
        }}
        // The dialog box is the sheet itself; a click on the element proper
        // (not on anything inside it) is a click on the backdrop.
        onClick={(e) => e.target === e.currentTarget && close()}
        className="menu-sheet fixed inset-y-0 right-0 left-auto m-0 h-dvh max-h-none w-full max-w-sm bg-(--bg) p-0 text-(--text) shadow-2xl open:animate-[rise_250ms_var(--ease-out-soft)] backdrop:bg-night/40 backdrop:backdrop-blur-sm backdrop:animate-[rise_200ms_ease-out]"
      >
        {open && (
          <div className="flex h-full flex-col">
            <div className="flex h-16 items-center justify-between border-b border-(--border) px-5">
              <Logo compact />
              <button
                type="button"
                onClick={close}
                className="grid size-10 place-items-center rounded-full text-(--heading) hover:bg-emerald/10"
                aria-label="Close menu"
              >
                <X className="size-5" aria-hidden />
              </button>
            </div>
            <nav aria-label="Site" className="flex-1 overflow-y-auto px-3 py-3">
              <ul onKeyDown={moveFocus}>
                {siteMenu.map((tab) => {
                  const expanded = section === tab.id;
                  return (
                    <li key={tab.id} className="border-b border-(--border)">
                      <button
                        type="button"
                        aria-expanded={expanded}
                        aria-controls={`${id}-${tab.id}`}
                        onClick={() => setSection(expanded ? null : tab.id)}
                        className="group flex w-full items-center justify-between px-2 py-4 text-left text-lg font-semibold text-(--heading)"
                      >
                        {tab.title}
                        <ChevronDown
                          className="size-5 transition-transform duration-200 group-aria-expanded:rotate-180"
                          aria-hidden
                        />
                      </button>
                      {/* Opens by animating the row from 0fr to 1fr; closed, it is inert. */}
                      <div
                        id={`${id}-${tab.id}`}
                        inert={!expanded}
                        className={cn(
                          "grid transition-[grid-template-rows] duration-250 ease-out-soft",
                          expanded ? "grid-rows-[1fr]" : "grid-rows-[0fr]",
                        )}
                      >
                        <div className="min-h-0 overflow-hidden">
                          <ul className="pb-3">
                            {tab.links.map((link) => (
                              <li key={link.href}>
                                <Link
                                  href={link.href}
                                  onClick={close}
                                  aria-current={isCurrent(link.href) ? "page" : undefined}
                                  className="flex items-center gap-3 rounded-xl px-2 py-2.5 text-[15px] text-(--text) hover:bg-emerald/10"
                                >
                                  <link.icon
                                    className="size-4.5 text-route dark:text-emerald"
                                    strokeWidth={1.75}
                                    aria-hidden
                                  />
                                  {link.title}
                                </Link>
                              </li>
                            ))}
                          </ul>
                        </div>
                      </div>
                    </li>
                  );
                })}
              </ul>
            </nav>
            <div className="border-t border-(--border) p-4">
              <ButtonLink href={getAppHref} size="lg" onClick={close} className="w-full">
                Get the app
              </ButtonLink>
            </div>
          </div>
        )}
      </dialog>
    </>
  );
}

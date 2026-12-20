"use client";

import { Pause, Play } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import type { Video } from "@/content/pictures";

type NetworkInformation = { saveData?: boolean };

/**
 * A short, silent loop across the full width of the page. It plays only when
 * the reader's settings allow motion (no reduced-motion preference, no data
 * saver) and only while it is on screen; the button pauses it (WCAG 2.2.2).
 * Without JavaScript, or with motion reduced, the first frame stays as a
 * still picture and the video file is never downloaded.
 *
 * On wide screens the box grows to full size as it scrolls into view and
 * shrinks a little as it scrolls away: CSS only (.street-video in globals.css).
 */
export function StreetVideo({ video, caption }: { video: Video; caption: string }) {
  const ref = useRef<HTMLVideoElement>(null);
  const [allowed, setAllowed] = useState(false);
  const [paused, setPaused] = useState(false);

  useEffect(() => {
    const q = window.matchMedia("(prefers-reduced-motion: no-preference)");
    const saveData = (navigator as Navigator & { connection?: NetworkInformation }).connection?.saveData === true;
    const update = () => setAllowed(q.matches && !saveData);
    update();
    q.addEventListener("change", update);
    return () => q.removeEventListener("change", update);
  }, []);

  useEffect(() => {
    const v = ref.current;
    if (!v || !allowed || paused) {
      v?.pause();
      return;
    }
    const seen = new IntersectionObserver(([entry]) => {
      // A browser that blocks autoplay rejects play(): the still stays.
      if (entry.isIntersecting) v.play().catch(() => undefined);
      else v.pause();
    });
    seen.observe(v);
    return () => {
      seen.disconnect();
      v.pause();
    };
  }, [allowed, paused]);

  return (
    <figure>
      <div
        className="street-video relative h-[clamp(240px,36vw,520px)] w-full overflow-hidden bg-(--surface)"
        data-placeholder="video"
      >
        <video
          ref={ref}
          className="absolute inset-0 size-full object-cover"
          poster={video.poster.src}
          muted
          loop
          playsInline
          preload="none"
          aria-hidden
          tabIndex={-1}
        >
          <source src={video.src} type="video/mp4" />
        </video>
        {allowed && (
          <button
            type="button"
            onClick={() => setPaused((p) => !p)}
            aria-label={paused ? "Play the video" : "Pause the video"}
            className="absolute right-4 bottom-4 grid size-11 place-items-center rounded-full bg-navy/80 text-white transition-colors duration-150 hover:bg-navy sm:right-6 sm:bottom-6"
          >
            {paused ? <Play className="size-5" aria-hidden /> : <Pause className="size-5" aria-hidden />}
          </button>
        )}
      </div>
      <figcaption className="mx-auto max-w-300 px-5 pt-3 text-[14px] text-(--muted) sm:px-8">{caption}</figcaption>
    </figure>
  );
}

"use client";

import { useEffect, useRef } from "react";
import { playbackUrl } from "@/lib/admin";

/** Spielt ein Mux-Video (HLS) zur Prüfung ab; hls.js nur, wenn der Browser HLS nicht selbst kann. */
export function VideoPlayer({ playbackId, poster }: { playbackId: string | null; poster?: string | null }) {
  const ref = useRef<HTMLVideoElement>(null);
  const src = playbackUrl(playbackId, {
    muxBase: process.env.NEXT_PUBLIC_MUX_STREAM_BASE,
    mockUrl: process.env.NEXT_PUBLIC_MOCK_VIDEO_URL,
  });

  useEffect(() => {
    const video = ref.current;
    if (!video || !src) return;
    if (video.canPlayType("application/vnd.apple.mpegurl")) {
      video.src = src;
      return;
    }
    let destroy: (() => void) | undefined;
    let cancelled = false;
    void import("hls.js").then(({ default: Hls }) => {
      if (cancelled || !Hls.isSupported()) return;
      const hls = new Hls();
      hls.loadSource(src);
      hls.attachMedia(video);
      destroy = () => hls.destroy();
    });
    return () => {
      cancelled = true;
      destroy?.();
    };
  }, [src]);

  if (!src) return null;
  return (
    <video
      ref={ref}
      className="admin-video"
      controls
      playsInline
      preload="metadata"
      poster={poster ?? undefined}
    />
  );
}

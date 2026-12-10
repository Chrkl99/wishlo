// Mux-API (Direct Upload, Clips). Ohne Schlüssel: null -> Mock-Modus.
// TODO-keys: Endpunkte mit echtem Konto gegenprüfen (docs/TODO-keys.md).

export interface MuxApi {
  createDirectUpload(videoId: string): Promise<{ uploadId: string; url: string }>;
  /** Ausschnitt aus einem fertigen Asset als neues Asset (Kürzen beim Upload). */
  createClip(assetId: string, videoId: string, startMs: number, endMs: number): Promise<void>;
  /** Asset endgültig löschen (Konto gelöscht, Video von der Moderation gelöscht). */
  deleteAsset(assetId: string): Promise<void>;
}

export function muxFromEnv(): MuxApi | null {
  const id = Deno.env.get("MUX_TOKEN_ID");
  const secret = Deno.env.get("MUX_TOKEN_SECRET");
  return id && secret ? new HttpMuxApi(id, secret) : null;
}

/** Passthrough-Kennung: Video-ID, bei Clips mit Suffix. */
export const CLIP_SUFFIX = ":clip";

class HttpMuxApi implements MuxApi {
  private readonly auth: string;

  constructor(id: string, secret: string) {
    this.auth = `Basic ${btoa(`${id}:${secret}`)}`;
  }

  private async post(path: string, body: unknown) {
    const res = await fetch(`https://api.mux.com${path}`, {
      method: "POST",
      headers: { Authorization: this.auth, "Content-Type": "application/json" },
      body: JSON.stringify(body),
    });
    if (!res.ok) throw new Error(`mux ${path} ${res.status}: ${await res.text()}`);
    return (await res.json()).data;
  }

  async deleteAsset(assetId: string) {
    const res = await fetch(`https://api.mux.com/video/v1/assets/${encodeURIComponent(assetId)}`, {
      method: "DELETE",
      headers: { Authorization: this.auth },
    });
    await res.body?.cancel();
    // 404: schon weg – gilt als erledigt
    if (!res.ok && res.status !== 404) throw new Error(`mux delete ${res.status}`);
  }

  async createDirectUpload(videoId: string) {
    const data = await this.post("/video/v1/uploads", {
      cors_origin: "*",
      new_asset_settings: { playback_policy: ["public"], passthrough: videoId, video_quality: "basic" },
    });
    return { uploadId: data.id as string, url: data.url as string };
  }

  async createClip(assetId: string, videoId: string, startMs: number, endMs: number) {
    await this.post("/video/v1/assets", {
      input: [{ url: `mux://assets/${assetId}`, start_time: startMs / 1000, end_time: endMs / 1000 }],
      playback_policy: ["public"],
      passthrough: `${videoId}${CLIP_SUFFIX}`,
    });
  }
}

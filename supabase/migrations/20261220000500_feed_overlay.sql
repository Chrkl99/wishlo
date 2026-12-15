-- Schritt 5: Feed-Overlay
-- "Zum Shop" / "Weitere Shops" öffnen die Shop-Links eines Videos. Der Klick
-- wird gezählt (ohne Personenbezug, wie bisher in offer_clicks) und die
-- Funktion liefert das Ziel:
--   wishlo:    bereinigter Link (normalized_url); Affiliate-Umwandlung folgt in Schritt 6
--   sponsored: der Link des Creators exakt wie eingegeben (original_url)
-- Ohne p_link_id: bei wishlo der Link mit dem niedrigsten aktuellen Preis,
-- sonst (kein aktueller Preis / sponsored) der erste Link.

create or replace function public.open_shop_link(
  p_video_id uuid,
  p_link_id  uuid default null,
  p_source   text default 'app'
)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_video public.videos;
  v_link  public.shop_links;
begin
  if p_source not in ('app', 'web') then
    raise exception 'source invalid' using errcode = '22023', hint = 'source';
  end if;
  select * into v_video from public.videos where id = p_video_id;
  if v_video.id is null or not app.can_view_video(v_video.id) then
    raise exception 'video not found' using errcode = 'WL404';
  end if;

  if p_link_id is not null then
    select * into v_link from public.shop_links s
    where s.id = p_link_id and s.video_id = v_video.id;
  elsif v_video.kind = 'wishlo' then
    select * into v_link from public.shop_links s
    where s.video_id = v_video.id
    order by app.current_price(s.fetch_status, s.availability, s.price_cents, s.currency, s.fetched_at)
               asc nulls last,
             s.position
    limit 1;
  else
    select * into v_link from public.shop_links s
    where s.video_id = v_video.id
    order by s.position
    limit 1;
  end if;

  if v_link.id is null then
    raise exception 'link not found' using errcode = 'WL404';
  end if;

  insert into public.offer_clicks as c (product_id, merchant, country, source, clicks)
  values (v_video.product_id, coalesce(v_link.merchant, v_link.host), 'DE', p_source, 1)
  on conflict (product_id, merchant, country, day, source) do update set clicks = c.clicks + 1;

  return case when v_video.kind = 'sponsored' then v_link.original_url
              else coalesce(v_link.normalized_url, v_link.original_url) end;
end;
$$;

revoke all on function public.open_shop_link(uuid, uuid, text) from public, anon;
grant execute on function public.open_shop_link(uuid, uuid, text) to authenticated;

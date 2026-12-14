-- Cliffhang 0004: public bucket for posters and banners. Only admins can upload or change files.
-- NOT YET APPLIED to the live project.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('cliffhang-art', 'cliffhang-art', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create policy "cliffhang art admin insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'cliffhang-art' and public.is_admin());
create policy "cliffhang art admin update" on storage.objects for update to authenticated
  using (bucket_id = 'cliffhang-art' and public.is_admin());
create policy "cliffhang art admin delete" on storage.objects for delete to authenticated
  using (bucket_id = 'cliffhang-art' and public.is_admin());

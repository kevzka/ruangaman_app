-- Private Realtime Broadcast access for per-report typing indicators.
-- Only the report owner and teachers allowed to access the report may join
-- or publish to the corresponding `report-chat-typing:<report_id>` topic.

drop policy if exists report_chat_typing_broadcast_select on realtime.messages;
create policy report_chat_typing_broadcast_select
on realtime.messages
for select
to authenticated
using (
  extension = 'broadcast'
  and split_part(realtime.topic(), ':', 1) = 'report-chat-typing'
  and exists (
    select 1
    from public.reports r
    where r.id::text = split_part(realtime.topic(), ':', 2)
      and (
        r.student_id = auth.uid()
        or (
          public.current_user_role() = 'teacher'::public.user_role
          and (
            r.assigned_teacher_id is null
            or r.assigned_teacher_id = auth.uid()
          )
        )
      )
  )
);

drop policy if exists report_chat_typing_broadcast_insert on realtime.messages;
create policy report_chat_typing_broadcast_insert
on realtime.messages
for insert
to authenticated
with check (
  extension = 'broadcast'
  and split_part(realtime.topic(), ':', 1) = 'report-chat-typing'
  and exists (
    select 1
    from public.reports r
    where r.id::text = split_part(realtime.topic(), ':', 2)
      and (
        r.student_id = auth.uid()
        or (
          public.current_user_role() = 'teacher'::public.user_role
          and (
            r.assigned_teacher_id is null
            or r.assigned_teacher_id = auth.uid()
          )
        )
      )
  )
);

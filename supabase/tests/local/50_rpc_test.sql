\set ON_ERROR_STOP 1
set role authenticated;
select set_config('request.jwt.claims','{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',false);
select 'read' as t, public.read_my_farm_fields_v1();
select 'own complaints visible' as t, count(*) from public.complaints;
-- save: rename f1, drop f2, add f3
select 'save' as t, public.save_my_farm_fields_v1((public.read_my_farm_fields_v1()->>'revision')::bigint,
  '[{"id":"f1","name":"North","crop":"wheat","area_acres":3},{"id":"f3","name":"New","crop":"maize","area_acres":1.25}]');
select 'after save' as t, public.read_my_farm_fields_v1();
-- stale revision must fail
do $$ begin
  perform public.save_my_farm_fields_v1(0, '[]');
  raise exception 'stale save was accepted';
exception when serialization_failure then raise notice 'stale save rejected: ok';
end $$;
-- invalid input must fail
do $$ begin
  perform public.save_my_farm_fields_v1((public.read_my_farm_fields_v1()->>'revision')::bigint, '[{"id":"a","name":"x","crop":"w","area_acres":0}]');
  raise exception 'zero area accepted';
exception when invalid_parameter_value then raise notice 'zero area rejected: ok';
end $$;
-- other user sees nothing of Ali's
select set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}',false);
select 'sara read' as t, public.read_my_farm_fields_v1();
select 'sara complaints' as t, count(*) from public.complaints;
-- anonymous rejected
select set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","is_anonymous":true}',false);
do $$ begin perform public.read_my_farm_fields_v1(); raise exception 'anon accepted';
exception when insufficient_privilege then raise notice 'anonymous rejected: ok'; end $$;
-- map table not readable by clients
do $$ begin perform 1 from public.auth_identity_map; raise exception 'map readable';
exception when insufficient_privilege then raise notice 'map hidden: ok'; end $$;
reset role;

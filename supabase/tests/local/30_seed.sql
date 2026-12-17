insert into auth.users (id, email) values
 ('11111111-1111-1111-1111-111111111111','ali@x.pk'), ('22222222-2222-2222-2222-222222222222','sara@x.pk');
insert into public.auth_identity_map values ('fb-ali','11111111-1111-1111-1111-111111111111','email', now());
insert into public.mobile_firebase_profiles (firebase_uid,name,role,district) values
 ('fb-ali','Ali','farmer','Faisalabad'), ('fb-unmapped','X','citizen',null), ('fb-admin','A','admin',null);
insert into public.farm_fields values ('fb-ali','f1','North plot','wheat',2.5), ('fb-ali','f2','South','cotton',1), ('fb-unmapped','f9','Z','rice',3);
insert into public.complaints (firebase_uid, body) values ('fb-ali','dry canal'), ('fb-unmapped','x');

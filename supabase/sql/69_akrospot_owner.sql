-- AkroSPOT (Poznań, Górczyn): przekazanie edycji profilu studiu i jego wydarzenia (Mikołajowy Aerial Meeting).
-- Działa dopiero, gdy AkroSPOT choć raz zaloguje się na aerial.cyrkarium.com adresem biuro@akrospot.pl
-- (Konto → link z maila). Wcześniej nic nie zmienia, więc można uruchomić ponownie.
-- Studio samo poprosiło o edycję mailem z tego adresu, więc profil oznaczamy jako potwierdzony.

update public.studios
   set created_by = (select id from auth.users where lower(email) = 'biuro@akrospot.pl'),
       verified = true, submitted_by_owner = true
 where id = 'abbae687-08f4-4de2-b695-833eeda24e3f'
   and exists (select 1 from auth.users where lower(email) = 'biuro@akrospot.pl');

update public.events
   set created_by = (select id from auth.users where lower(email) = 'biuro@akrospot.pl')
 where studio_id = 'abbae687-08f4-4de2-b695-833eeda24e3f'
   and date_start >= current_date
   and exists (select 1 from auth.users where lower(email) = 'biuro@akrospot.pl');

-- kontrola: przy studiu i wydarzeniach powinien być adres AkroSPOT (pusto/admin = jeszcze się nie zalogowali)
select 'studio' as co, s.name, u.email as edytuje, s.verified
  from public.studios s left join auth.users u on u.id = s.created_by
 where s.id = 'abbae687-08f4-4de2-b695-833eeda24e3f'
union all
select 'wydarzenie', e.title, u.email, null
  from public.events e left join auth.users u on u.id = e.created_by
 where e.studio_id = 'abbae687-08f4-4de2-b695-833eeda24e3f' and e.date_start >= current_date;

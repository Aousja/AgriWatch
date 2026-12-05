import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../supabase/config';
import { useSupabaseAuth } from '../supabase/useSupabaseAuth';
import { authorityApi } from '../supabase/authorityApi';

const api = authorityApi(supabase);
const field = 'block w-full rounded border border-line bg-surface p-2';
const button = 'rounded bg-primary text-white px-4 py-2 disabled:opacity-50';
const card = 'space-y-3 rounded-xl border border-line bg-surface p-4';

export default function AuthorityOperations({ admin = false }) {
  const { user, loading, signIn, signOut, error } = useSupabaseAuth();
  if (loading) return <p role="status">Checking session…</p>;
  if (!user) return <main className="mx-auto max-w-xl space-y-4 p-5">
    <h1 className="text-2xl font-semibold">Authority sign-in</h1>
    <p>Use the Google account linked to your verified organization membership.</p>
    {error && <p role="alert">Sign-in failed. Try again.</p>}
    <button className={button} onClick={() => signIn(`${window.location.origin}/authority`, { forceAccountChoice: true })}>
      Continue with Google
    </button>
    {import.meta.env.VITE_ENABLE_AUTHORITY_PILOT_PASSWORD === 'true' &&
      ['localhost', '127.0.0.1'].includes(window.location.hostname) && <PilotPasswordSignIn />}
    <p><Link to="/login">Back to AgriWatch sign-in</Link></p>
  </main>;
  return <main className="mx-auto max-w-5xl space-y-5 p-5">
    <h1 className="text-2xl font-semibold">{admin ? 'Organization access' : 'Authority cases'}</h1>
    {!admin && <button type="button" onClick={signOut}>Sign out</button>}
    {admin ? <MembershipDesk key={user.id} /> : <CaseDesk key={user.id} />}
  </main>;
}

function PilotPasswordSignIn() {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function submit(event) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const email = String(form.get('email') ?? '').trim();
    if (!/^aw-pilot-[a-z0-9-]+@example\.invalid$/.test(email)) {
      setError('Enter an approved synthetic pilot email.');
      return;
    }
    setBusy(true);
    setError('');
    try {
      const { error: signInError } = await supabase.auth.signInWithPassword({
        email, password: String(form.get('password') ?? ''),
      });
      if (signInError) setError('Demo sign-in failed.');
    } catch {
      setError('Demo sign-in is unavailable.');
    } finally {
      setBusy(false);
    }
  }
  return <form className={card} onSubmit={submit}>
    <h2 className="font-semibold">Local demo sign-in</h2>
    <label>Demo email<input name="email" type="email" autoComplete="username" className={field} required /></label>
    <label>Password<input name="password" type="password" autoComplete="current-password" className={field} required /></label>
    {error && <p role="alert">{error}</p>}
    <button className={button} disabled={busy}>Sign in to demo</button>
  </form>;
}

function MembershipDesk() {
  const [directory, setDirectory] = useState(null);
  const [message, setMessage] = useState('');
  const [busy, setBusy] = useState(false);
  const [selected, setSelected] = useState(null);
  async function load() {
    setDirectory(null);
    try { setDirectory(await api.directory()); }
    catch { setMessage('Organization access is unavailable.'); }
  }
  useEffect(() => { void load(); }, []);
  async function review(event) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    setBusy(true);
    setMessage('');
    try {
      await api.reviewMembership({
        requestRef: form.get('request'), organization: form.get('organization'),
        jurisdiction: form.get('jurisdiction'), designation: form.get('designation'),
        capabilities: form.getAll('capability'), action: form.get('action'), reason: form.get('reason'),
      });
      setMessage('Membership review recorded.');
      setSelected(null);
      await load();
    } catch { setMessage('Review failed. Confirm the verified identity, organization, jurisdiction and administrator access.'); }
    finally { setBusy(false); }
  }
  return <>
    <p role="status">{message}</p>
    <button type="button" onClick={load} disabled={busy}>Refresh directory</button>
    {directory && <>
      <section className={card}>
        <h2 className="font-semibold">Memberships</h2>
        {directory.memberships.length === 0 && <p>No memberships recorded.</p>}
        {directory.memberships.map(member => <div key={member.id} className="border-b border-line pb-2">
          <p>{member.organization_name} · {member.jurisdiction} · {member.designation} · {member.active ? 'Active' : 'Inactive'}</p>
          <p>{member.capabilities.join(', ')}</p>
          {member.request_ref && <button type="button" onClick={() => setSelected(member)}>Review membership</button>}
        </div>)}
      </section>
      <form key={selected?.id ?? 'new'} onSubmit={review} className={card}>
        <label>Access request reference<input name="request" className={field} defaultValue={selected?.request_ref} required /></label>
        <label>Verified organization<select name="organization" className={field} defaultValue={selected?.organization_id ?? ''} required>
          <option value="">Select organization</option>
          {directory.organizations.map(o => <option key={o.id} value={o.id}>{o.name}{o.active ? '' : ' (inactive)'}</option>)}
        </select></label>
        <label>Jurisdiction<select name="jurisdiction" className={field} defaultValue={selected?.jurisdiction_id ?? ''} required>
          <option value="">Select jurisdiction</option>
          {directory.jurisdictions.map(j => <option key={j.id} value={j.id}>{j.district}, {j.province}</option>)}
        </select></label>
        <label>Designation<input name="designation" className={field} defaultValue={selected?.designation ?? ''} /></label>
        <fieldset><legend>Capabilities</legend>
          {directory.capabilities.map(cap => <label key={cap} className="mr-3 inline-block">
            <input type="checkbox" name="capability" value={cap} defaultChecked={selected?.capabilities.includes(cap)} /> {cap}
          </label>)}
        </fieldset>
        <label>Decision<select className={field} name="action">
          <option value="approve">Approve or update</option><option value="revoke">Revoke</option>
        </select></label>
        <label>Review reason<textarea name="reason" className={field} minLength={3} required /></label>
        <button className={button} disabled={busy}>Record decision</button>
        {selected && <button type="button" onClick={() => setSelected(null)}>New review</button>}
      </form>
    </>}
  </>;
}

export function availableActions(member, report) {
  const caps = member.capabilities;
  const state = report.status;
  const active = !['Resolved', 'Closed'].includes(state);
  const actions = [];
  const add = (condition, capability, id, label) => {
    if (condition && caps.includes(capability)) actions.push({ id, label });
  };
  add(state === 'Pending assignment', 'case.route', 'assign', 'Assign');
  if (report.assigned) {
    add(state === 'Assigned', 'case.review', 'review', 'Start review');
    add(['Under review', 'In progress', 'More information required'].includes(state), 'case.respond', 'respond', 'Record response');
    add(['Under review', 'In progress'].includes(state), 'case.respond', 'request_information', 'Request information');
    add(['Under review', 'In progress'].includes(state), 'case.resolve', 'resolve', 'Resolve');
    add(state === 'Resolved', 'case.close', 'close', 'Close');
    add(active, 'case.refer', 'refer', 'Refer');
    add(active, 'case.escalate', 'escalate', 'Escalate');
  }
  add(report.transfer_to_me, 'case.review', 'accept_transfer', 'Accept transfer');
  add(report.transfer_to_me, 'case.review', 'decline_transfer', 'Decline transfer');
  return actions;
}

function CaseDesk() {
  const [memberships, setMemberships] = useState(null);
  const [memberId, setMemberId] = useState('');
  const [cases, setCases] = useState(null);
  const [error, setError] = useState('');
  const [refresh, setRefresh] = useState(0);
  useEffect(() => {
    let active = true;
    api.workspace().then(({ memberships: rows }) => {
      if (active) {
        setMemberships(rows);
        setMemberId(current => rows.some(row => row.id === current) ? current : rows[0]?.id ?? '');
      }
    }).catch(() => { if (active) setError('Membership access could not be verified.'); });
    return () => { active = false; };
  }, [refresh]);
  useEffect(() => {
    if (!memberId || !memberships) return;
    let active = true;
    api.cases(memberId).then(rows => { if (active) setCases(rows); })
      .catch(() => { if (active) setError('Cases could not be loaded.'); });
    return () => { active = false; };
  }, [memberId, memberships]);
  function reload() {
    setCases(null); setMemberships(null); setError(''); setRefresh(value => value + 1);
  }
  const member = memberships?.find(row => row.id === memberId);
  return <>
    <button type="button" onClick={reload}>Refresh access and cases</button>
    {error && <p role="alert">{error}</p>}
    {memberships?.length === 0 && <p>No active organization membership.</p>}
    {member && <>
      <label>Membership<select className={field} value={memberId} onChange={event => { setCases(null); setError(''); setMemberId(event.target.value); }}>
        {memberships.map(row => <option key={row.id} value={row.id}>{row.organization} · {row.jurisdiction}</option>)}
      </select></label>
      {cases?.length === 0 && <p>No cases in this membership’s scope.</p>}
      {cases?.map(report => <CaseCard key={memberId + report.id + report.revision} member={member} report={report} reload={reload} />)}
    </>}
  </>;
}

function CaseCard({ member, report, reload }) {
  const [action, setAction] = useState('');
  const [destinations, setDestinations] = useState(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [attempt, setAttempt] = useState(null);
  const needsDestination = ['assign', 'refer', 'escalate'].includes(action);
  useEffect(() => {
    if (!needsDestination) return;
    let active = true;
    api.destinations(report.id, member.id, action)
      .then(rows => { if (active) setDestinations(rows); })
      .catch(() => { if (active) setError('Recipients could not be verified.'); });
    return () => { active = false; };
  }, [action, needsDestination, member.id, report.id]);
  async function submit(event) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const message = form.get('message').trim();
    const destination = needsDestination ? form.get('destination') : null;
    const signature = JSON.stringify([action, destination, message]);
    const requestId = attempt?.signature === signature ? attempt.requestId : crypto.randomUUID();
    setAttempt({ signature, requestId });
    setBusy(true);
    setError('');
    try {
      await api.act({ caseId: report.id, memberId: member.id, revision: report.revision, action, message, requestId, destination });
      reload();
    } catch { setError('Action failed or the case changed. Retry the same action or refresh.'); }
    finally { setBusy(false); }
  }
  const actions = availableActions(member, report);
  return <section className={card}>
    <h2 className="font-semibold">{report.ref} · {report.category}</h2>
    <p>{report.district} · {report.status}</p><p>{report.description}</p>
    {report.events?.map((item, index) => <p key={index}>{item.kind} · {item.message}</p>)}
    {actions.length > 0 && <form onSubmit={submit} className="space-y-2">
      <label>Case action<select className={field} value={action} required disabled={busy}
        onChange={event => { setAction(event.target.value); setDestinations(null); setError(''); }}>
        <option value="">Select action</option>{actions.map(option => <option key={option.id} value={option.id}>{option.label}</option>)}
      </select></label>
      {needsDestination && <label>Eligible recipient<select name="destination" className={field} required disabled={busy || !destinations?.length}>
        <option value="">{destinations?.length === 0 ? 'No eligible recipients' : 'Select recipient'}</option>
        {destinations?.map(row => <option key={row.id} value={row.id}>{row.organization} · {row.jurisdiction}</option>)}
      </select></label>}
      <label>Reporter-visible message<textarea className={field} name="message" minLength={3} maxLength={4000} required disabled={busy} /></label>
      <button className={button} disabled={busy || !action || (needsDestination && !destinations?.length)}>Record action</button>
    </form>}
    {error && <p role="alert">{error}</p>}
  </section>;
}

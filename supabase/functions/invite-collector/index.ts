import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function respond(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (request: Request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (request.method !== 'POST') {
    return respond({ error: 'Method not allowed.' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return respond({ error: 'Supabase function environment is incomplete.' }, 500);
  }

  const authorization = request.headers.get('Authorization');
  if (!authorization) return respond({ error: 'Sign in as an admin.' }, 401);
  const accessToken = authorization.replace(/^Bearer\s+/i, '');

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: authData, error: authError } =
    await authClient.auth.getUser(accessToken);
  if (authError || !authData.user) {
    return respond({ error: 'The current session is invalid.' }, 401);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: adminProfile, error: profileError } = await adminClient
    .from('app_documents')
    .select('payload')
    .eq('collection', 'users')
    .eq('id', authData.user.id)
    .maybeSingle();
  if (profileError) {
    return respond({ error: 'Could not verify administrator access.' }, 500);
  }
  if (adminProfile?.payload?.role !== 'admin') {
    return respond({ error: 'Only administrators can invite collectors.' }, 403);
  }

  let input: Record<string, unknown>;
  try {
    input = await request.json();
  } catch {
    return respond({ error: 'The invitation request is invalid.' }, 400);
  }

  const email = typeof input.email === 'string' ? input.email.trim() : '';
  const fname = typeof input.fname === 'string' ? input.fname.trim() : '';
  const lname = typeof input.lname === 'string' ? input.lname.trim() : '';
  if (
    !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email) ||
    !fname ||
    !lname ||
    fname.length > 100 ||
    lname.length > 100
  ) {
    return respond(
      { error: 'Provide valid email, first name, and last name values.' },
      400,
    );
  }

  const { data: invitation, error: invitationError } =
    await adminClient.auth.admin.inviteUserByEmail(email, {
      data: { fname, lname, role: 'collector' },
    });
  if (invitationError || !invitation.user) {
    return respond(
      { error: invitationError?.message ?? 'Could not create the invitation.' },
      400,
    );
  }

  const invitedUser = invitation.user;
  const { data: existingProfile, error: existingProfileError } =
    await adminClient
      .from('app_documents')
      .select('payload')
      .eq('collection', 'users')
      .eq('id', invitedUser.id)
      .maybeSingle();
  if (existingProfileError) {
    const { error: deleteUserError } = await adminClient.auth.admin.deleteUser(
      invitedUser.id,
    );
    if (!deleteUserError) {
      await adminClient
        .from('app_documents')
        .delete()
        .eq('collection', 'users')
        .eq('id', invitedUser.id);
    }
    return respond({ error: 'Could not prepare the collector profile.' }, 500);
  }

  const payload = {
    ...(existingProfile?.payload ?? {}),
    email,
    fname,
    lname,
    role: 'collector',
  };
  const { error: saveProfileError } = await adminClient
    .from('app_documents')
    .upsert(
      { collection: 'users', id: invitedUser.id, payload },
      { onConflict: 'collection,id' },
    );
  if (saveProfileError) {
    const { error: deleteUserError } = await adminClient.auth.admin.deleteUser(
      invitedUser.id,
    );
    const { error: deleteProfileError } = await adminClient
      .from('app_documents')
      .delete()
      .eq('collection', 'users')
      .eq('id', invitedUser.id);
    return respond(
      {
        error:
          deleteUserError || deleteProfileError
            ? `Could not set the collector role (${saveProfileError.message}) or fully remove the incomplete invitation (${deleteUserError?.message ?? 'user removed'}; ${deleteProfileError?.message ?? 'profile removed'}).`
            : `Could not set the collector role; the incomplete invitation was removed (${saveProfileError.message}).`,
      },
      500,
    );
  }

  return respond({ invited: true, email });
});

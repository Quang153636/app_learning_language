// Human-operated only. One synthetic Account per invocation. No credentials in argv, disk or console.
const { createInterface } = require('node:readline/promises');
const { Writable } = require('node:stream');
const { isDeepStrictEqual } = require('node:util');
const { policies } = require('./d11-sandbox.cjs');
let step = 'preflight',
  publicFailure = '';
async function main() {
  const alias = process.argv[2];
  const mode = process.argv[3] || 'register';
  if (
    !/^[ABCDEF]$/.test(alias) ||
    !['register', 'continue'].includes(mode) ||
    !process.stdin.isTTY ||
    !process.stdout.isTTY
  )
    throw Error();
  const email = 'd11-' + alias.toLowerCase() + '@example.test';
  let muted = false;
  const output = new Writable({
    write(chunk, enc, cb) {
      if (!muted) process.stdout.write(chunk);
      cb();
    },
  });
  const input = createInterface({
    input: process.stdin,
    output,
    terminal: true,
    historySize: 0,
  });
  async function answer(prompt, hidden = false) {
    console.log('\n' + prompt);
    muted = hidden;
    try {
      return await input.question(hidden ? '' : '> ');
    } finally {
      muted = false;
      if (hidden) process.stdout.write('\n');
    }
  }
  async function confirm(prompt, word) {
    step = {
      ACCEPT: 'TERMS_CONFIRM',
      READ: 'PRIVACY_CONFIRM',
      REGISTER: 'HIBP_CONFIRM',
      COMPLETE: 'I05_CONFIRM',
      RULES: 'RULES_CONFIRM',
    }[word];
    const value = await answer(
      '--- ' +
        step +
        ' ---\n' +
        prompt +
        '\nNhập chính xác ' +
        word +
        ' rồi nhấn Enter. Nhập khác để dừng.',
    );
    if (value !== word) {
      publicFailure =
        'Xác nhận tại máy không khớp. Chưa gửi yêu cầu tiếp theo. Không có lỗi HTTP.';
      throw Error();
    }
    return true;
  }
  let token = '';
  async function call(
    label,
    path,
    body,
    method = body ? 'POST' : 'GET',
    headers = {},
  ) {
    step = label;
    const res = await fetch('http://127.0.0.1:3011/api/v1/' + path, {
      method,
      redirect: 'error',
      signal: AbortSignal.timeout(30000),
      headers: {
        ...headers,
        ...(token ? { authorization: 'Bearer ' + token } : {}),
        ...(body ? { 'content-type': 'application/json' } : {}),
      },
      body: body ? JSON.stringify(body) : undefined,
    }).catch(() => {
      publicFailure = 'HTTP_UNAVAILABLE. Kiểm tra Backend D11 tại 127.0.0.1:3011.';
      throw Error();
    });
    if (!res.ok) {
      const code = (await res.json().catch(() => ({}))).code;
      publicFailure =
        'HTTP ' + res.status + (/^[A-Z_]{2,50}$/.test(code) ? ' ' + code : '');
      throw Error();
    }
    return res.status === 204 ? null : res.json();
  }
  try {
    const docs = await call('M07', 'policies/current');
    if (!isDeepStrictEqual(docs, policies())) {
      publicFailure = 'POLICY_MISMATCH. Kiểm tra đúng Backend D11 và policy v3.';
      throw Error();
    }
    console.log('D11 synthetic only - ' + email);
    let password;
    if (mode === 'register') {
      console.log(docs.terms.text);
      const termsAccepted = await confirm('Tôi đồng ý Điều khoản v3', 'ACCEPT');
      console.log(docs.privacy.text);
      const privacyAcknowledged = await confirm(
        'Tôi xác nhận đã đọc Thông báo quyền riêng tư v3',
        'READ',
      );
      await confirm(
        'I01 sẽ kiểm tra mật khẩu qua HIBP như trong policy. Tiếp tục?',
        'REGISTER',
      );
      const policy = {
        termsAccepted,
        privacyAcknowledged,
        termsVersion: docs.terms.version,
        privacyVersion: docs.privacy.version,
      };
      step = 'PASSWORD_INPUT';
      password = await answer('Mật khẩu thử riêng, 15–256 ký tự (ẩn):', true);
      const { attemptId, flowSecret } = await call(
        'I01',
        'registrations/email',
        { email, password, displayName: 'D11 ' + alias, ...policy },
      );
      if (!/^[a-f0-9-]{36}$/.test(attemptId) || !flowSecret) throw Error();
      const base = 'registrations/' + attemptId + '/';
      await call('I03', base + 'verification-requests', { flowSecret });
      step = 'OTP_INPUT';
      const code = await answer(
        'Nhập OTP cho đúng Account từ http://127.0.0.1:8026 (ẩn):',
        true,
      );
      await call('I04', base + 'email-verifications', { flowSecret, code });
      await confirm('Hoàn tất đăng ký với hai xác nhận trên?', 'COMPLETE');
      await call('I05', base + 'completion', { flowSecret, ...policy });
      console.log(
        'I05 OK. Nếu bị gián đoạn sau đây, chạy lại với tham số continue.',
      );
    } else password = await answer('Mật khẩu Account D11 đã tạo (ẩn):', true);
    const session = await call('I10', 'sessions', {
      email,
      password,
      rememberMe: false,
    });
    password = undefined;
    token = session.token;
    if (
      !token ||
      (await call('I11', 'me/session')).accountId !== session.accountId
    )
      throw Error();
    const profile = await call('M01', 'me/profile');
    if (profile.ageEligibility === 'UNKNOWN') {
      step = 'AGE_INPUT';
      const declaration = await answer(
        'Tự khai báo tuổi. Nhập DECLARED_ADULT hoặc UNDER_18, Enter để dừng:',
      );
      if (!['DECLARED_ADULT', 'UNDER_18'].includes(declaration)) throw Error();
      const updated = await call(
        'M06',
        'me/age-declarations',
        { declaration },
        'POST',
        { 'If-Match': '"profile-' + profile.version + '"' },
      );
      if (updated.ageEligibility !== 'DECLARED_ADULT') return;
    } else if (profile.ageEligibility !== 'DECLARED_ADULT') return;
    console.log(docs.communityRules.text);
    await confirm('Chấp thuận riêng Rules v1 để kiểm thử nội bộ?', 'RULES');
    await call('M08', 'me/community-rule-acceptances', {
      rulesVersion: docs.communityRules.version,
    });
    console.log(
      'D11 ' + alias + ' M08 OK. Không có quyền staff hoặc đăng công khai.',
    );
  } finally {
    input.close();
    if (token) {
      const saved = step;
      try {
        await call('I12', 'me/session', undefined, 'DELETE');
      } catch {
        console.error('I12 chưa xác nhận thu hồi phiên.');
      }
      token = '';
      step = saved;
    }
  }
}
main().catch(() => {
  console.error(
    'Dừng tại ' +
      step +
      '. ' +
      publicFailure +
      ' Không gửi credential, OTP hoặc token.',
  );
  process.exitCode = 1;
});

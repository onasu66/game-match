/** Public legal / support pages + ops contact (placeholder until confirmed). */

export const DEFAULT_SUPPORT_EMAIL = "support@example.invalid";

export type LegalEnvLike = {
  SUPPORT_EMAIL?: string;
};

export function readSupportEmail(env: LegalEnvLike = {}): string {
  const raw = env.SUPPORT_EMAIL?.trim();
  return raw && raw.length > 0 ? raw : DEFAULT_SUPPORT_EMAIL;
}

function esc(s: string): string {
  return s.replace(/[&<>"']/g, (c) => {
    switch (c) {
      case "&":
        return "&amp;";
      case "<":
        return "&lt;";
      case ">":
        return "&gt;";
      case '"':
        return "&quot;";
      default:
        return "&#39;";
    }
  });
}

function pageShell(opts: {
  title: string;
  body: string;
  supportEmail: string;
}): string {
  const email = esc(opts.supportEmail);
  return `<!DOCTYPE html>
<html lang="ja">
<head>
  <meta charset="utf-8"/>
  <meta name="viewport" content="width=device-width,initial-scale=1"/>
  <title>${esc(opts.title)} · Game Duo</title>
  <style>
    :root { color-scheme: light; --ink:#111; --muted:#444; --bg:#f7fbff; --card:#fff; --accent:#d81b60; --line:#c5d6e8; }
    * { box-sizing: border-box; }
    body { margin:0; font-family: "Hiragino Sans","Noto Sans JP",system-ui,sans-serif; background:linear-gradient(160deg,#e8f7ff,#fff7fb 45%,#fff); color:var(--ink); line-height:1.65; }
    main { max-width:42rem; margin:0 auto; padding:2rem 1.25rem 3rem; }
    h1 { font-size:1.75rem; margin:0 0 .5rem; }
    h2 { font-size:1.15rem; margin:1.75rem 0 .5rem; }
    p,li { color:var(--muted); }
    a { color:var(--accent); }
    .brand { font-weight:900; letter-spacing:.02em; color:var(--accent); margin-bottom:.25rem; }
    .card { background:var(--card); border:2px solid var(--line); border-radius:18px; padding:1.25rem 1.35rem; box-shadow:0 10px 30px rgba(20,40,80,.06); }
    nav { display:flex; flex-wrap:wrap; gap:.75rem 1rem; margin:1rem 0 1.5rem; font-size:.95rem; }
    footer { margin-top:2rem; font-size:.85rem; color:var(--muted); }
  </style>
</head>
<body>
  <main>
    <div class="brand">Game Duo</div>
    <h1>${esc(opts.title)}</h1>
    <nav>
      <a href="/privacy">プライバシーポリシー</a>
      <a href="/terms">利用規約</a>
      <a href="/support">サポート</a>
    </nav>
    <div class="card">${opts.body}</div>
    <footer>運営連絡先: <a href="mailto:${email}">${email}</a>（差し替え予定の仮アドレスの場合あり）</footer>
  </main>
</body>
</html>`;
}

export function privacyHtml(supportEmail: string): string {
  return pageShell({
    title: "プライバシーポリシー",
    supportEmail,
    body: `
      <p>最終更新: 2026-12-07</p>
      <p>Game Duo（以下「本アプリ」）は、マッチ募集と任意の音声通話を提供します。本ポリシーは収集する情報とその扱いを説明します。</p>
      <h2>収集する情報</h2>
      <ul>
        <li>アカウント: メール、パスワード（ハッシュ）、表示名、生年月日（18歳以上確認）</li>
        <li>プロフィール: 好きなタイトルなど任意入力</li>
        <li>UGC: 募集文、ランクメモ、通報内容・コメント、評価スコア</li>
        <li>課金関連: ポイント残高・履歴、購入記録（決済事業者経由の場合あり）</li>
        <li>通話: LiveKit 経由のリアルタイム音声（本サービスのサーバーに通話音声を永続保存する実装はありません）</li>
      </ul>
      <h2>利用目的</h2>
      <ul>
        <li>アカウント認証、年齢確認、マッチング、通話、安全対策（通報・ブロック）</li>
        <li>ポイント消費・購入の処理と不正防止</li>
        <li>法令に基づく対応、サービス改善</li>
      </ul>
      <h2>共有</h2>
      <p>インフラ（Cloudflare・LiveKit 等）および決済事業者に、サービス提供に必要な範囲で処理を委託することがあります。販売目的での第三者提供は行いません。</p>
      <h2>保管・削除</h2>
      <p>アカウント削除を申請すると、表示名・メール等の個人情報を匿名化し、ログイン不能にします。監査・安全・課金記録のため一部データは匿名化された ID 付きで残る場合があります。</p>
      <h2>お問い合わせ</h2>
      <p>プライバシーに関する問い合わせ: <a href="mailto:${esc(supportEmail)}">${esc(supportEmail)}</a></p>
    `,
  });
}

export function termsHtml(supportEmail: string): string {
  return pageShell({
    title: "利用規約",
    supportEmail,
    body: `
      <p>最終更新: 2026-12-07</p>
      <p>本規約は Game Duo の利用条件です。登録・利用により本規約に同意したものとみなします。</p>
      <h2>対象年齢</h2>
      <p>18歳以上のみ利用できます。虚偽の年齢申告は禁止です。</p>
      <h2>禁止事項</h2>
      <ul>
        <li>ハラスメント、差別、脅迫、なりすまし</li>
        <li>チートの勧誘、違法行為、スパム</li>
        <li>他ユーザーの個人情報の無断公開</li>
        <li>サービス妨害、不正アクセス、自動化による濫用</li>
      </ul>
      <h2>UGC・モデレーション</h2>
      <p>募集文や通話中の発言は利用者の責任です。通報・ブロック機能を備え、違反が確認された場合はアカウント制限や削除を行うことがあります。</p>
      <h2>マイク</h2>
      <p>マイク利用は任意です。権限拒否でも聞き取り専用などで参加できます。</p>
      <h2>ポイント・課金</h2>
      <p>デジタルコンテンツの購入条件は各ストア／決済画面の表示に従います。返金は各プラットフォームのポリシーによります。</p>
      <h2>免責</h2>
      <p>マッチングや通話の結果、他利用者の行為について、法令で認められる範囲で責任を負いません。サービスは予告なく変更・終了する場合があります。</p>
      <h2>連絡先</h2>
      <p><a href="mailto:${esc(supportEmail)}">${esc(supportEmail)}</a></p>
    `,
  });
}

export function supportHtml(supportEmail: string): string {
  const email = esc(supportEmail);
  return pageShell({
    title: "サポート・アカウント削除",
    supportEmail,
    body: `
      <p>Game Duo のサポート窓口です。</p>
      <h2>お問い合わせ</h2>
      <p>メール: <a href="mailto:${email}">${email}</a></p>
      <p>通報・迷惑行為・不具合・プライバシーの問い合わせを受け付けます。返信まで数日かかる場合があります。</p>
      <h2>アプリ内での通報・ブロック</h2>
      <ul>
        <li>募集詳細の参加者メニュー、または通話メンバーから「通報」「ブロック」</li>
        <li>通報はサーバーに保存され、運営が D1 の reports テーブルを確認します（管理画面は未公開）</li>
        <li>ブロックすると相手の募集が一覧から消え、相互の新規参加を妨げます</li>
      </ul>
      <h2>アカウント削除（Play / App Store 要件）</h2>
      <p><strong>アプリ内:</strong> ログイン → プロフィール → 「アカウント削除」→ 確認ダイアログで実行。完了後ログアウトします。</p>
      <p><strong>Web（アプリが使えない場合）:</strong></p>
      <ol>
        <li>登録メールアドレスと、削除希望の旨を <a href="mailto:${email}">${email}</a> に送る</li>
        <li>本人確認のうえ、運営がアカウントを匿名化／無効化する（通常数営業日）</li>
      </ol>
      <p>削除後、表示名やメールは復元できません。課金・通報の監査記録は匿名 ID 付きで残る場合があります。</p>
      <h2>関連リンク</h2>
      <ul>
        <li><a href="/privacy">プライバシーポリシー</a></li>
        <li><a href="/terms">利用規約</a></li>
      </ul>
    `,
  });
}

/**
 * End-to-end smoke against a running local API (default http://127.0.0.1:8787).
 */
const BASE = process.env.API_BASE || "http://127.0.0.1:8787";

async function req(path: string, init: RequestInit = {}) {
  const res = await fetch(`${BASE}${path}`, {
    ...init,
    headers: {
      "Content-Type": "application/json",
      ...(init.headers || {}),
    },
  });
  const json = await res.json().catch(() => ({}));
  return { status: res.status, json };
}

function assert(cond: unknown, msg: string): asserts cond {
  if (!cond) throw new Error(msg);
}

async function main() {
  const stamp = Date.now();
  const hostEmail = `host_${stamp}@example.com`;
  const guestEmail = `guest_${stamp}@example.com`;

  // under 18 must fail
  const under = await req("/auth/register", {
    method: "POST",
    body: JSON.stringify({
      email: `kid_${stamp}@example.com`,
      password: "password123",
      displayName: "Kid",
      birthDate: "2015-01-01",
    }),
  });
  assert(under.status === 403, `expected 403 for under-18, got ${under.status}`);

  const hostReg = await req("/auth/register", {
    method: "POST",
    body: JSON.stringify({
      email: hostEmail,
      password: "password123",
      displayName: "HostPlayer",
      birthDate: "2000-05-05",
      favoriteGames: ["Valorant"],
    }),
  });
  assert(hostReg.status === 201, `host register failed: ${JSON.stringify(hostReg.json)}`);
  const hostToken = hostReg.json.token as string;

  const guestReg = await req("/auth/register", {
    method: "POST",
    body: JSON.stringify({
      email: guestEmail,
      password: "password123",
      displayName: "GuestPlayer",
      birthDate: "1998-01-01",
    }),
  });
  assert(guestReg.status === 201, `guest register failed`);
  const guestToken = guestReg.json.token as string;

  const games = await req("/games");
  assert(games.json.games?.length === 6, "expected 6 games");

  const created = await req("/listings", {
    method: "POST",
    headers: { Authorization: `Bearer ${hostToken}` },
    body: JSON.stringify({
      game: "Valorant",
      rankNote: "金〜ダイヤ",
      slots: 5,
      description: "ランク募集",
      voiceOptional: true,
    }),
  });
  assert(created.status === 201, `create listing failed: ${JSON.stringify(created.json)}`);
  const listingId = created.json.listing.id as string;

  const join = await req(`/listings/${listingId}/join`, {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
  });
  assert(join.status === 200, `join failed: ${JSON.stringify(join.json)}`);
  assert(
    join.json.listing.members.length === 2,
    `expected 2 members, got ${join.json.listing.members.length}`,
  );

  const detail = await req(`/listings/${listingId}`, {
    headers: { Authorization: `Bearer ${guestToken}` },
  });
  assert(
    detail.json.listing.members.some(
      (m: { displayName: string }) => m.displayName === "GuestPlayer",
    ),
    "guest missing from listing detail",
  );

  // Non-member cannot get call token
  const outsiderReg = await req("/auth/register", {
    method: "POST",
    body: JSON.stringify({
      email: `out_${stamp}@example.com`,
      password: "password123",
      displayName: "Outsider",
      birthDate: "1999-06-01",
    }),
  });
  assert(outsiderReg.status === 201, "outsider register failed");
  const outsiderToken = outsiderReg.json.token as string;
  const denied = await req(`/listings/${listingId}/call-token`, {
    method: "POST",
    headers: { Authorization: `Bearer ${outsiderToken}` },
  });
  assert(denied.status === 403, `expected 403 for non-member call, got ${denied.status}`);

  const call = await req(`/listings/${listingId}/call-token`, {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
  });
  if (call.status === 503) {
    console.log("LiveKit secrets not set locally — call-token returned 503 (expected without keys)");
  } else {
    assert(call.status === 200, `call-token failed: ${JSON.stringify(call.json)}`);
    assert(typeof call.json.url === "string" && call.json.url.startsWith("wss://"), "missing LiveKit url");
    assert(typeof call.json.token === "string" && call.json.token.length > 20, "missing LiveKit token");
    assert(call.json.roomName === `listing-${listingId}`, "unexpected room name");
    assert(call.json.listing?.game === "Valorant" || typeof call.json.listing?.game === "string", "call-token missing listing context");
    const payloadB64 = (call.json.token as string).split(".")[1];
    const payload = JSON.parse(
      Buffer.from(payloadB64.replace(/-/g, "+").replace(/_/g, "/"), "base64").toString("utf8"),
    );
    assert(payload.video?.roomJoin === true, "token missing roomJoin");
    assert(payload.video?.room === `listing-${listingId}`, "token room mismatch");
    assert(typeof payload.sub === "string" && payload.sub.length > 0, "token sub missing");
  }

  // Host can mark listing as in_game; guests cannot.
  const guestStatus = await req(`/listings/${listingId}/status`, {
    method: "PATCH",
    headers: { Authorization: `Bearer ${guestToken}` },
    body: JSON.stringify({ status: "in_game" }),
  });
  assert(guestStatus.status === 403, `expected 403 guest status, got ${guestStatus.status}`);
  const inGame = await req(`/listings/${listingId}/status`, {
    method: "PATCH",
    headers: { Authorization: `Bearer ${hostToken}` },
    body: JSON.stringify({ status: "in_game" }),
  });
  assert(inGame.status === 200, `host in_game failed: ${JSON.stringify(inGame.json)}`);
  assert(inGame.json.listing?.status === "in_game", "status not in_game");
  const reopen = await req(`/listings/${listingId}/status`, {
    method: "PATCH",
    headers: { Authorization: `Bearer ${hostToken}` },
    body: JSON.stringify({ status: "open" }),
  });
  assert(reopen.status === 200 && reopen.json.listing?.status === "open", "reopen failed");

  // Free tier: second open listing without points should be blocked (402)
  const second = await req("/listings", {
    method: "POST",
    headers: { Authorization: `Bearer ${hostToken}` },
    body: JSON.stringify({
      game: "Minecraft",
      slots: 3,
      description: "should fail for free",
    }),
  });
  assert(
    second.status === 402 || second.status === 403,
    `expected free listing limit 402/403, got ${second.status}`,
  );

  const billing = await req("/billing/status", {
    headers: { Authorization: `Bearer ${hostToken}` },
  });
  assert(billing.status === 200, `billing status failed: ${JSON.stringify(billing.json)}`);
  assert(billing.json.isPremium === false, "expected free plan");
  assert(billing.json.maxOpenListings === 1, "expected free maxOpenListings=1");
  assert(billing.json.pointsBalance === 0, "expected 0 points");
  assert(
    Array.isArray(billing.json.packs) && billing.json.packs.length >= 3,
    "expected point packs",
  );
  assert(billing.json.costs?.extraListing === 50, "expected extra listing cost 50");
  assert(billing.json.costs?.call === 20, "expected call cost 20");

  if (billing.json.mockPurchaseAvailable) {
    const mockPts = await req("/billing/mock-purchase", {
      method: "POST",
      headers: { Authorization: `Bearer ${hostToken}` },
      body: JSON.stringify({ product: "points_100" }),
    });
    assert(mockPts.status === 200, `mock points failed: ${JSON.stringify(mockPts.json)}`);
    assert(mockPts.json.pointsBalance === 100, "expected 100 points");
    assert(mockPts.json.user?.pointsBalance === 100, "user.pointsBalance should be 100");

    const paidListing = await req("/listings", {
      method: "POST",
      headers: { Authorization: `Bearer ${hostToken}` },
      body: JSON.stringify({
        game: "Minecraft",
        slots: 3,
        description: "points-paid second listing",
      }),
    });
    assert(
      paidListing.status === 201,
      `points listing failed: ${JSON.stringify(paidListing.json)}`,
    );
    assert(paidListing.json.pointsSpent === 50, "expected 50 points spent");
    assert(paidListing.json.pointsBalance === 50, "expected 50 points left");

    const mockPrem = await req("/billing/mock-purchase", {
      method: "POST",
      headers: { Authorization: `Bearer ${hostToken}` },
      body: JSON.stringify({ product: "premium_30d" }),
    });
    assert(mockPrem.status === 200, `mock premium failed: ${JSON.stringify(mockPrem.json)}`);
    assert(mockPrem.json.isPremium === true, "expected premium after mock");
  }

  // Ratings + reports
  const hostId = hostReg.json.user.id as string;
  const guestId = guestReg.json.user.id as string;

  const rateSelf = await req(`/listings/${listingId}/ratings`, {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
    body: JSON.stringify({ toUserId: guestId, score: 5 }),
  });
  assert(rateSelf.status === 400, `expected 400 rating self, got ${rateSelf.status}`);

  const rate = await req(`/listings/${listingId}/ratings`, {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
    body: JSON.stringify({ toUserId: hostId, score: 5 }),
  });
  assert(rate.status === 201, `rate failed: ${JSON.stringify(rate.json)}`);
  assert(rate.json.rating?.score === 5, "expected score 5");

  const rateUpdate = await req(`/listings/${listingId}/ratings`, {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
    body: JSON.stringify({ toUserId: hostId, score: 4 }),
  });
  assert(rateUpdate.status === 200, `rate update failed: ${JSON.stringify(rateUpdate.json)}`);
  assert(rateUpdate.json.rating?.updated === true, "expected updated flag");

  const outsiderRate = await req(`/listings/${listingId}/ratings`, {
    method: "POST",
    headers: { Authorization: `Bearer ${outsiderToken}` },
    body: JSON.stringify({ toUserId: hostId, score: 3 }),
  });
  assert(outsiderRate.status === 403, `expected 403 outsider rate, got ${outsiderRate.status}`);

  const hostSummary = await req("/ratings/me", {
    headers: { Authorization: `Bearer ${hostToken}` },
  });
  assert(hostSummary.status === 200, `ratings/me failed: ${JSON.stringify(hostSummary.json)}`);
  assert(hostSummary.json.summary?.count === 1, "expected 1 rating received");
  assert(hostSummary.json.summary?.averageScore === 4, "expected average 4");

  const detailWithRatings = await req(`/listings/${listingId}`, {
    headers: { Authorization: `Bearer ${guestToken}` },
  });
  assert(
    detailWithRatings.json.listing.myRatings?.some(
      (r: { toUserId: string; score: number }) =>
        r.toUserId === hostId && r.score === 4,
    ),
    "expected myRatings on listing detail",
  );

  const reasons = await req("/reports/reasons", {
    headers: { Authorization: `Bearer ${guestToken}` },
  });
  assert(reasons.status === 200, "reports/reasons failed");
  assert(
    Array.isArray(reasons.json.reasons) && reasons.json.reasons.length >= 4,
    "expected report reasons",
  );

  const report = await req(`/listings/${listingId}/reports`, {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
    body: JSON.stringify({
      reportedUserId: hostId,
      reason: "harassment",
      comment: "smoke test report",
    }),
  });
  assert(report.status === 201, `report failed: ${JSON.stringify(report.json)}`);

  const reportDup = await req(`/listings/${listingId}/reports`, {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
    body: JSON.stringify({
      reportedUserId: hostId,
      reason: "spam",
    }),
  });
  assert(reportDup.status === 409, `expected 409 duplicate report, got ${reportDup.status}`);

  // Legal static pages
  for (const path of ["/privacy", "/terms", "/support"] as const) {
    const page = await fetch(`${BASE}${path}`);
    assert(page.status === 200, `${path} expected 200, got ${page.status}`);
    const html = await page.text();
    assert(html.includes("Game Duo"), `${path} missing brand`);
    assert(html.includes("support@") || html.includes("@"), `${path} missing contact`);
  }

  // Blocks: guest blocks host → host listing hidden; host cannot be re-joined after leave isn't needed —
  // outsider blocked from joining host listing after host blocks outsider.
  const blockOut = await req("/blocks", {
    method: "POST",
    headers: { Authorization: `Bearer ${hostToken}` },
    body: JSON.stringify({ userId: outsiderReg.json.user.id }),
  });
  assert(blockOut.status === 200, `block failed: ${JSON.stringify(blockOut.json)}`);

  const blockedJoin = await req(`/listings/${listingId}/join`, {
    method: "POST",
    headers: { Authorization: `Bearer ${outsiderToken}` },
  });
  assert(
    blockedJoin.status === 403,
    `expected 403 join when blocked, got ${blockedJoin.status}`,
  );

  const guestBlocksHost = await req("/blocks", {
    method: "POST",
    headers: { Authorization: `Bearer ${guestToken}` },
    body: JSON.stringify({ userId: hostId }),
  });
  assert(guestBlocksHost.status === 200, "guest block host failed");
  const listAsGuest = await req("/listings", {
    headers: { Authorization: `Bearer ${guestToken}` },
  });
  assert(listAsGuest.status === 200, "listings after block failed");
  assert(
    !(listAsGuest.json.listings as { id: string }[]).some((l) => l.id === listingId),
    "blocked host listing should be hidden from guest list",
  );

  const unblock = await req(`/blocks/${hostId}`, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${guestToken}` },
  });
  assert(unblock.status === 200, `unblock failed: ${JSON.stringify(unblock.json)}`);

  // Account delete (use outsider so host/guest fixtures stay for summary)
  const del = await req("/auth/account", {
    method: "DELETE",
    headers: { Authorization: `Bearer ${outsiderToken}` },
  });
  assert(del.status === 200, `account delete failed: ${JSON.stringify(del.json)}`);
  const meGone = await req("/auth/me", {
    headers: { Authorization: `Bearer ${outsiderToken}` },
  });
  assert(meGone.status === 401, `expected 401 after delete, got ${meGone.status}`);

  // Explicit mock-off path (production-like)
  if (process.env.SMOKE_EXPECT_MOCK_OFF === "1") {
    assert(
      billing.json.mockPurchaseAvailable === false,
      "expected mockPurchaseAvailable=false when SMOKE_EXPECT_MOCK_OFF=1",
    );
    const mockDenied = await req("/billing/mock-purchase", {
      method: "POST",
      headers: { Authorization: `Bearer ${hostToken}` },
      body: JSON.stringify({ product: "points_100" }),
    });
    assert(
      mockDenied.status === 403,
      `expected 403 mock when off, got ${mockDenied.status}`,
    );
  }

  console.log("SMOKE OK");
  console.log(
    JSON.stringify(
      {
        hostEmail,
        guestEmail,
        listingId,
        members: detail.json.listing.members.map((m: { displayName: string }) => m.displayName),
        callTokenStatus: call.status,
        roomName: call.json.roomName ?? null,
        pointsSpentOnCall: call.json.pointsSpent ?? null,
        billing: {
          isPremium: billing.json.isPremium,
          pointsBalance: billing.json.pointsBalance,
          mockPurchaseAvailable: billing.json.mockPurchaseAvailable,
        },
        ratings: hostSummary.json.summary,
        reportId: report.json.report?.id ?? null,
        accountDeleteStatus: del.status,
      },
      null,
      2,
    ),
  );
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});

// Generator for the five desktop windows. Same structure as Graphite Warm (1d),
// re-skinned per direction. Used by run_script to rewrite the .dc.html cards.
globalThis.buildWindow = function (id, t) {
  const ui = t.ui, mono = t.mono, disp = t.disp || t.ui;
  const R = t.r || 9;
  const ink = t.ink, dim = t.dim, faint = t.faint, hov = t.hov, panel = t.panel, bg = t.bg;
  const acc = t.acc, alert = t.alert, accInk = t.accInk, accSoft = t.accSoft, line = t.line;
  const hoverBg = ' style-hover="background:' + hov + '"';
  const tr = ';transition:background .13s ease';

  const globe = (c) => `<svg style="flex:none" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c2.5 2.6 2.5 15.4 0 18M12 3c-2.5 2.6-2.5 15.4 0 18"/></svg>`;
  const lock = (c) => `<svg style="flex:none" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="1.8" stroke-linecap="round"><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7.5a4 4 0 0 1 8 0V11"/></svg>`;
  const dot = (kind, ring) => {
    const S = 9;
    if (kind === 'online') return `<div style="position:absolute;right:-2px;bottom:-2px;width:9px;height:9px;border-radius:9px;background:${t.on};box-shadow:0 0 0 1.8px ${ring}"></div>`;
    if (kind === 'away') return `<div style="position:absolute;right:-2px;bottom:-2px;width:9px;height:9px;border-radius:9px;background:${t.away};box-shadow:0 0 0 1.8px ${ring};display:flex;align-items:center;justify-content:center"><svg width="6" height="6" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"><path d="M12 7.5v5l3.5 2"/></svg></div>`;
    if (kind === 'dnd') return `<div style="position:absolute;right:-2px;bottom:-2px;width:9px;height:9px;border-radius:9px;background:${t.dnd};box-shadow:0 0 0 1.8px ${ring}"></div>`;
    return `<div style="position:absolute;right:-2px;bottom:-2px;width:9px;height:9px;border-radius:9px;background:${ring};box-shadow:0 0 0 1.8px ${ring},inset 0 0 0 1.9px ${dim}"></div>`;
  };
  const av = (init, col, size, rad, kind, ring, tint) => `<div style="width:${size}px;height:${size}px;flex:none;border-radius:50%;background:${col};color:${tint || '#fff'};display:flex;align-items:center;justify-content:center;font:500 ${Math.round(size * 0.35)}px/1 ${ui};position:relative;transition:transform .24s cubic-bezier(.34,1.56,.64,1),box-shadow .2s ease" style-hover="transform:scale(1.09) rotate(-2.5deg);box-shadow:0 8px 18px rgba(0,0,0,.22)">${init}${kind ? dot(kind, ring) : ''}</div>`;
  const mark = (S, Rr) => {
    const w = +(S * 0.44).toFixed(1), ht = +(S * 0.31).toFixed(1), r1 = +(S * 0.1).toFixed(1), r2 = +(S * 0.025).toFixed(1), rg = +(S * 0.028).toFixed(1);
    return `<div style="width:${S}px;height:${S}px;flex:none;border-radius:${Rr}px;background:#1A1917;position:relative">
<div style="position:absolute;left:${+(S * 0.2).toFixed(1)}px;top:${+(S * 0.25).toFixed(1)}px;width:${w}px;height:${ht}px;border-radius:${r1}px ${r1}px ${r1}px ${r2}px;background:#EDEAE4"></div>
<div style="position:absolute;left:${+(S * 0.38).toFixed(1)}px;top:${+(S * 0.45).toFixed(1)}px;width:${w}px;height:${ht}px;border-radius:${r1}px ${r1}px ${r2}px ${r1}px;background:#E8A33D;box-shadow:-${rg}px -${rg}px 0 ${rg}px #1A1917"></div>
</div>`;
  };
  const mi = (icon, label, sub, col) => `<div style="padding:9px 13px;display:flex;align-items:flex-start;gap:11px${tr}"${hoverBg}>
<div style="width:17px;flex:none;color:${col || dim};padding-top:1px">${icon}</div>
<div><div style="font:400 13px/1.25 ${ui};color:${col || ink}">${label}</div>${sub ? `<div style="margin-top:4px;font:400 11px/1.35 ${ui};color:${dim}">${sub}</div>` : ''}</div>
</div>`;
  const ic = {
    invite: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><circle cx="9" cy="8" r="3.2"/><path d="M3 19c0-3.3 2.7-5 6-5s6 1.7 6 5"/><path d="M17 9h4M19 7v4"/></svg>`,
    gear: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><circle cx="12" cy="12" r="3"/><path d="M12 3v2.5M12 18.5V21M4.2 7.5l2.2 1.3M17.6 15.2l2.2 1.3M19.8 7.5l-2.2 1.3M6.4 15.2l-2.2 1.3"/></svg>`,
    people: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><circle cx="12" cy="8" r="3.2"/><path d="M6 19c0-3.3 2.7-5 6-5s6 1.7 6 5"/></svg>`,
    leave: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M14 5H6v14h8"/><path d="M13 12h8M18 9l3 3-3 3"/></svg>`,
    plus: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M12 5v14M5 12h14"/></svg>`,
    info: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.8v.4"/></svg>`,
    bell: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M4 5l16 14M17.5 17.5A7 7 0 0 1 5 13V9a7 7 0 0 1 12-5"/><path d="M9 19a3 3 0 0 0 6 0"/></svg>`,
    pencil: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M4 20h4l11-11-4-4L4 16z"/></svg>`,
    folder: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/></svg>`,
    x: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>`
  };
  const menuBox = (pos, items) => `<div style="position:absolute;${pos};width:268px;padding:5px 0;border-radius:12px;background:${panel};box-shadow:0 18px 40px rgba(0,0,0,${t.dark ? '.5' : '.22'}),0 0 0 1px ${line};z-index:9;text-align:left">${items}</div>`;
  const sep = `<div style="height:1px;margin:5px 0;background:${line}"></div>`;

  // ---------- title bar ----------
  const iconBtn = (inner, extra) => `<div style="width:26px;height:26px;border-radius:8px;display:flex;align-items:center;justify-content:center;position:relative;color:${dim}${extra || ''}${tr}" style-hover="background:${hov}">${inner}</div>`;
  const dlRow = (name, meta, kind) => `<div style="padding:10px 14px;display:flex;align-items:center;gap:11px${tr}"${hoverBg}>
<div style="width:34px;height:34px;flex:none;border-radius:8px;background:${hov};display:flex;align-items:center;justify-content:center;position:relative;color:${dim}">${kind === 'img'
    ? `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="11" r="1.8"/><path d="M4 18l5-4 4 3 3-2 4 3"/></svg>`
    : `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M21.5 11.5l-8.7 8.7a5 5 0 0 1-7-7l8-8a3.3 3.3 0 0 1 4.7 4.7l-8 8a1.6 1.6 0 0 1-2.3-2.3l7.3-7.3"/></svg>`}<div style="position:absolute;right:-3px;top:-3px;width:13px;height:13px;border-radius:8px;background:${t.on};box-shadow:0 0 0 2px ${panel};display:flex;align-items:center;justify-content:center"><svg width="8" height="8" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"><path d="M5 13l4 4 10-10"/></svg></div></div>
<div style="min-width:0"><div style="font:500 12.5px/1.3 ${ui};color:${ink};overflow:hidden;white-space:nowrap;text-overflow:ellipsis">${name}</div><div style="margin-top:4px;font:400 11px/1 ${ui};color:${dim}">${meta}</div></div>
</div>`;
  const titleBar = `<div style="height:42px;flex:none;background:${t.bar};border-bottom:1px solid ${line};display:flex;align-items:center;gap:14px;padding:0 14px;font-family:${ui}">
<div style="display:flex;align-items:center;gap:8px">
<div style="width:12px;height:12px;border-radius:50%;background:#FF5F57"></div>
<div style="width:12px;height:12px;border-radius:50%;background:#FEBC2E"></div>
<div style="width:12px;height:12px;border-radius:50%;background:#28C840"></div>
</div>
<div style="display:flex;align-items:center;gap:7px;height:26px;padding:0 10px;border-radius:7px;background:${hov};color:${ink};font:500 12px/1 ${ui}"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><rect x="4" y="4" width="16" height="7" rx="2"/><rect x="4" y="14" width="16" height="6" rx="2"/></svg>Acme Labs<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M7 10l5 5 5-5"/></svg></div>
<div style="display:flex;align-items:center;gap:6px">
<div style="height:26px;padding:0 11px;border-radius:7px;background:${t.tab};box-shadow:0 1px 2px rgba(0,0,0,.08);color:${ink};display:flex;align-items:center;font:500 12px/1 ${ui}">eng-platform</div>
${iconBtn(`<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round"><path d="M12 5v14M5 12h14"/></svg>`)}
</div>
<div style="margin-left:auto;display:flex;align-items:center;gap:8px;color:${dim}">
<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M15 6l-6 6 6 6"/></svg>
<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M9 6l6 6-6 6"/></svg>
${iconBtn(`@<div style="position:absolute;top:4px;right:4px;width:6px;height:6px;border-radius:4px;background:${alert}"></div>`, `;font:400 14px/1 ${ui}`)}
${iconBtn(`<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M6 4h12v17l-6-4.5L6 21z"/></svg>`)}
<div onClick="{{ toggleDownloads${id} }}" style="width:26px;height:26px;border-radius:8px;display:flex;align-items:center;justify-content:center;position:relative;cursor:pointer;color:${dim}${tr}" style-hover="background:${hov}"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 7.5v7M8.8 11.3L12 14.5l3.2-3.2"/></svg>
<sc-if value="{{ downloadsOpen${id} }}" hint-placeholder-val="{{ false }}"><div style="position:absolute;top:32px;right:-4px;width:322px;border-radius:12px;background:${panel};box-shadow:0 18px 40px rgba(0,0,0,${t.dark ? '.5' : '.22'}),0 0 0 1px ${line};overflow:hidden;z-index:9;text-align:left">
<div style="padding:12px 14px;display:flex;align-items:center;border-bottom:1px solid ${line}"><span style="font:600 13.5px/1 ${ui};color:${ink}">Downloads</span><span style="margin-left:auto;font:500 11.5px/1 ${ui};color:${acc}">Clear all</span></div>
${dlRow('queue-depth-0910.png', '248 kB · Downloaded', 'img')}
${dlRow('inc-2211-timeline.csv', '18 kB · Downloaded', 'file')}
${dlRow('checkout-worker-flame.svg', '1.2 MB · Downloaded', 'file')}
</div></sc-if>
</div>
<div style="width:24px;height:24px;border-radius:50%;background:${t.me};color:#fff;display:flex;align-items:center;justify-content:center;font:500 10px/1 ${ui};position:relative">RS<div style="position:absolute;right:-1px;bottom:-1px;width:8px;height:8px;border-radius:5px;background:${t.on};box-shadow:0 0 0 1.6px ${t.bar}"></div></div>
</div>
</div>`;

  // ---------- sidebar ----------
  const row = (inner, extra) => `<div style="display:flex;align-items:center;gap:9px;padding:${t.rowPad};border-radius:${R}px${extra || ''}${tr}"${hoverBg}>${inner}</div>`;
  const chan = (icon, name, badge, mute, active) => row(
    `${icon}<span style="font:${badge || active ? 600 : 400} 13.5px/1 ${ui};overflow:hidden;white-space:nowrap;text-overflow:ellipsis">${name}</span>` +
    (badge ? `<span style="margin-left:auto;font:500 10.5px/1 ${mono};color:${alert}">${badge}</span>` : '') +
    (mute ? `<svg style="margin-left:auto;flex:none" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="${dim}" stroke-width="1.8" stroke-linecap="round"><path d="M4 5l16 14M17.5 17.5A7 7 0 0 1 5 13V9a7 7 0 0 1 12-5"/><path d="M9 19a3 3 0 0 0 6 0"/></svg>` : ''),
    active ? `;background:${t.active};color:${ink}` : `;color:${t.sideInk}`);
  const dm = (init, col, name, kind) => row(`${av(init, col, 20, 50, kind, t.sideBg, '#fff')}<span style="font:400 13.5px/1 ${ui}">${name}</span>`, `;color:${t.sideInk}`);
  const secTitle = (txt, right) => `<div style="padding:15px 8px 6px;display:flex;align-items:center"><span style="font:500 10.5px/1 ${ui};letter-spacing:.08em;text-transform:uppercase;color:${dim}">${txt}</span>${right ? `<span style="margin-left:auto;font:400 11px/1 ${ui};color:${dim}">${right}</span>` : ''}</div>`;
  const sidebar = `<div style="width:${t.sideW}px;flex:none;background:${t.sideBg};border-right:1px solid ${line};display:flex;flex-direction:column">
<div style="padding:15px 14px 12px;display:flex;flex-direction:column;gap:12px">
<div style="display:flex;align-items:center;gap:9px">
<div onClick="{{ toggleTeam${id} }}" style="position:relative;display:flex;align-items:center;gap:7px;min-width:0;cursor:pointer">
<span style="font:${t.dispW} 16px/1.2 ${disp};letter-spacing:-.015em;color:${ink};overflow:hidden;white-space:nowrap;text-overflow:ellipsis">Acme Engineering</span>
<svg style="flex:none" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="${dim}" stroke-width="2" stroke-linecap="round"><path d="M7 10l5 5 5-5"/></svg>
<sc-if value="{{ teamOpen${id} }}" hint-placeholder-val="{{ false }}">${menuBox('top:26px;left:-8px',
    mi(ic.invite, 'Invite people', 'Add or invite people to the team') + mi(ic.gear, 'Team settings') + mi(ic.people, 'Manage members') + mi(ic.leave, 'Leave team', '', alert) + sep + mi(ic.plus, 'Create a team'))}</sc-if>
</div>
<div style="margin-left:auto;width:26px;height:26px;flex:none;border-radius:8px;background:${hov};display:flex;align-items:center;justify-content:center;color:${ink};font:400 15px/1 ${ui}${tr}" style-hover="background:${t.hov2}">+</div>
</div>
<div style="height:32px;border-radius:${R}px;background:${hov};display:flex;align-items:center;gap:8px;padding:0 10px;color:${dim};font:400 12.5px/1 ${ui}"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="M20 20l-4.5-4.5"/></svg>Jump to…<span style="margin-left:auto;font:500 10.5px/1 ${mono}">⌘K</span></div>
</div>
<div style="flex:1;overflow:hidden;padding:0 7px">
<div style="display:flex;flex-direction:column;gap:1px;padding-top:2px">
${row(`<svg style="flex:none" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="${dim}" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H8l-5 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg><span style="font:400 13.5px/1 ${ui}">Threads</span><span style="margin-left:auto;font:500 10.5px/1 ${mono};color:${alert}">2</span>`, `;color:${t.sideInk}`)}
${row(`<svg style="flex:none" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="${dim}" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M4 20h4l11-11-4-4L4 16z"/></svg><span style="font:400 13.5px/1 ${ui}">Drafts</span><span style="margin-left:auto;font:500 10.5px/1 ${mono};color:${dim}">2</span>`, `;color:${t.sideInk}`)}
</div>
${secTitle('Unread')}
<div style="display:flex;flex-direction:column;gap:1px">
${chan(globe(acc), 'eng-platform', '12', false, true)}
${chan(lock(alert), 'inc-2211-checkout', '4')}
</div>
${secTitle('Channels', '12')}
<div style="display:flex;flex-direction:column;gap:1px">
${chan(lock(dim), 'design-review')}
${chan(globe(dim), 'deploys', null, true)}
${chan(globe(dim), 'general')}
${chan(lock(dim), 'hiring-backend')}
</div>
${secTitle('Direct')}
<div style="display:flex;flex-direction:column;gap:1px">
${dm('JK', t.jk, 'Jules Kaur', 'online')}
${dm('DM', t.dv, 'Dev Mehta', 'away')}
${dm('MW', t.mw, 'Mara Wolde', 'offline')}
${dm('PR', t.pr, 'Priya Raman', 'dnd')}
</div>
</div>
</div>`;

  // ---------- main column ----------
  const hdrCount = (icon, n) => `<div style="display:flex;align-items:center;gap:4px"><svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round">${icon}</svg><span style="font:500 11.5px/1 ${mono}">${n}</span></div>`;
  const chanHeader = `<div style="height:56px;flex:none;border-bottom:1px solid ${line};display:flex;align-items:center;gap:11px;padding:0 18px;background:${t.headerBg || 'transparent'}">
<div style="flex:none;display:flex;align-items:center;gap:9px">
<svg width="16" height="16" viewBox="0 0 24 24" fill="${t.star}" stroke="${t.star}" stroke-width="1.4" stroke-linejoin="round"><path d="M12 4l2.4 5.3 5.6.6-4.2 3.9 1.2 5.7L12 16.6 6.9 19.5l1.2-5.7L4 9.9l5.6-.6z"/></svg>
${globe(dim)}
<span onClick="{{ toggleChannel${id} }}" style="position:relative;display:flex;align-items:center;gap:8px;cursor:pointer">
<span style="font:${t.dispW} ${t.titleSize}px/1 ${disp};letter-spacing:-.015em;color:${ink};white-space:nowrap">eng-platform</span>
<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="${dim}" stroke-width="2" stroke-linecap="round"><path d="M7 10l5 5 5-5"/></svg>
<sc-if value="{{ channelOpen${id} }}" hint-placeholder-val="{{ false }}">${menuBox('top:28px;left:-10px',
    mi(ic.info, 'View info') + mi(ic.bell, 'Notification preferences') + mi(ic.pencil, 'Edit channel header') + sep + mi(ic.folder, 'Move to…') + mi(ic.x, 'Leave channel', '', alert))}</sc-if>
</span>
</div>
<div style="flex:none;display:flex;align-items:center;gap:12px;color:${dim}">
${hdrCount('<path d="M9 4h12l-2 7 3 3-7 2-4 6-1-8-4-3z"/>', 3)}
${hdrCount('<path d="M14 3v5h5"/><path d="M19 8v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h7z"/>', 18)}
${hdrCount('<circle cx="9" cy="8" r="3.2"/><path d="M3 19c0-3.3 2.7-5 6-5s6 1.7 6 5"/><path d="M16 5.5a3 3 0 0 1 0 5.4M17.5 14c2.2.5 3.5 2.1 3.5 5"/>', 14)}
</div>
<div style="margin-left:auto;flex:none;display:flex;align-items:center;gap:8px">
<div style="display:flex;align-items:center;transition:gap .34s cubic-bezier(.22,1.7,.5,1)" style-hover="gap:9px">
<div style="width:24px;height:24px;border-radius:50%;background:${t.jk};box-shadow:0 0 0 2px ${bg};color:#fff;display:flex;align-items:center;justify-content:center;font:500 9.5px/1 ${ui}">JK</div>
<div style="width:24px;height:24px;border-radius:50%;background:${t.dv};box-shadow:0 0 0 2px ${bg};margin-left:-7px;color:#fff;display:flex;align-items:center;justify-content:center;font:500 9.5px/1 ${ui};position:relative;z-index:0;transition:transform .24s cubic-bezier(.34,1.56,.64,1),box-shadow .2s ease,margin .16s ease" style-hover="transform:scale(1.24) translateY(-4px);z-index:3;box-shadow:0 0 0 2px currentColor,0 6px 14px rgba(0,0,0,.28)">DM</div>
<div style="width:24px;height:24px;border-radius:50%;background:${hov};box-shadow:0 0 0 2px ${bg};margin-left:-7px;color:${dim};display:flex;align-items:center;justify-content:center;font:500 9.5px/1 ${ui};position:relative;z-index:0;transition:transform .24s cubic-bezier(.34,1.56,.64,1),box-shadow .2s ease,margin .16s ease" style-hover="transform:scale(1.24) translateY(-4px);z-index:3">+9</div>
</div>
<div style="height:30px;border-radius:${R}px;padding:0 12px;background:${hov};display:flex;align-items:center;gap:7px;font:500 12px/1 ${ui};color:${ink}${tr}" style-hover="background:${t.hov2}"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M15 10l5-3v10l-5-3z"/><rect x="3" y="7" width="12" height="10" rx="2"/></svg>Call</div>
${iconBtn(`<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.8v.4"/></svg>`)}
${iconBtn(`<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="5" cy="12" r="1.3"/><circle cx="12" cy="12" r="1.3"/><circle cx="19" cy="12" r="1.3"/></svg>`)}
</div>
</div>`;

  const bodyText = (txt, extra) => t.bubble
    ? `<div style="margin-top:${extra ? 4 : 6}px;width:fit-content;max-width:660px;background:${t.bubbleBg};border-radius:14px 14px 14px 5px;padding:9px 13px;box-shadow:${t.bubbleShadow};font:400 ${t.body}px/1.55 ${ui};color:${ink}">${txt}</div>`
    : `<div style="margin-top:${extra ? 3 : 5}px;max-width:680px;font:400 ${t.body}px/1.55 ${ui};color:${ink}">${txt}</div>`;
  const gutterLine = (time, txt) => t.bubble
    ? bodyText(txt, true)
    : `<div style="margin-top:3px;display:flex;align-items:baseline;max-width:680px;font:400 ${t.body}px/1.55 ${ui};color:${ink}">${time ? `<span style="width:0;font:400 10px/1.55 ${mono};color:${dim};transform:translateX(-49px);white-space:nowrap">${time}</span>` : ''}<span>${txt}</span></div>`;
  const nameRow = (name, time, badge) => `<div style="display:flex;align-items:baseline;gap:8px"><span style="font:600 13.5px/1 ${ui};color:${ink}">${name}</span><span style="font:400 11px/1 ${mono};color:${dim}">${time}</span>${badge || ''}</div>`;
  const code = `<div style="margin-top:9px;max-width:${t.bubble ? 540 : 560}px;border:1px solid ${line};border-radius:10px;overflow:hidden;background:${t.codeBg}">
<div style="padding:8px 12px;display:flex;align-items:center;gap:9px;border-bottom:1px solid ${line};background:${t.codeHead}"><span style="font:500 10.5px/1 ${mono};letter-spacing:.06em;text-transform:uppercase;color:${dim}">${t.codeLang}</span><div style="margin-left:auto;display:flex;align-items:center;gap:5px;font:500 11px/1 ${ui};color:${dim};transition:color .13s ease" style-hover="color:${acc}"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><rect x="9" y="9" width="11" height="11" rx="2"/><path d="M15 5H6a2 2 0 0 0-2 2v9"/></svg>Copy</div></div>
<div style="padding:11px 13px;font:450 12.5px/1.7 ${mono};white-space:pre;overflow:hidden;color:${t.codeInk}">${t.code}</div>
</div>`;
  const toolbarBtn = (inner, solid) => `<div style="width:28px;height:28px;border-radius:8px;display:flex;align-items:center;justify-content:center;color:${solid ? ink : dim};${solid ? `background:${hov};` : ''}transition:background .13s ease,color .13s ease" style-hover="background:${hov};color:${ink}">${inner}</div>`;
  const hoverToolbar = `<div style="position:absolute;top:-30px;right:0;display:flex;align-items:center;gap:2px;padding:3px;border-radius:10px;background:${panel};box-shadow:0 4px 14px rgba(0,0,0,${t.dark ? '.45' : '.16'}),0 0 0 1px ${line};opacity:.6;transition:opacity .15s ease,transform .15s ease" style-hover="opacity:1;transform:translateY(-1px)">
<div style="width:28px;height:28px;border-radius:8px;display:flex;align-items:center;justify-content:center;font:400 14px/1 ${ui};transition:transform .13s ease" style-hover="transform:scale(1.2)">👍</div>
<div style="width:28px;height:28px;border-radius:8px;display:flex;align-items:center;justify-content:center;font:400 14px/1 ${ui};transition:transform .13s ease" style-hover="transform:scale(1.2)">✅</div>
${toolbarBtn(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><circle cx="12" cy="12" r="8.5"/><path d="M9 14.5a4 4 0 0 0 6 0M9.3 9.5v.4M14.7 9.5v.4"/><path d="M18 4.5h4M20 2.5v4"/></svg>`)}
<div style="width:1px;height:18px;margin:0 2px;background:${line}"></div>
${toolbarBtn(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H8l-5 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>`)}
${toolbarBtn(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M6 4h12v17l-6-4.5L6 21z"/></svg>`)}
${toolbarBtn(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="5" cy="12" r="1.3"/><circle cx="12" cy="12" r="1.3"/><circle cx="19" cy="12" r="1.3"/></svg>`, true)}
</div>`;
  const msg = (init, col, kind, name, time, inner, badge, pinned) => `<div style="display:flex;gap:13px${pinned ? ';padding-top:30px' : ''}">
${av(init, col, 36, t.avR, kind, bg, '#fff')}
<div style="min-width:0;flex:1;position:relative">${pinned ? hoverToolbar + `<div style="display:flex;align-items:center;gap:7px;margin-bottom:6px;font:500 11px/1 ${ui};color:${dim}"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M9 4h9l-2 7 3 3-7 2-4 6-1-8-4-3z"/></svg>Pinned by Jules Kaur</div>` : ''}
${nameRow(name, time, badge)}
${inner}
</div>
</div>`;
  const reactions = `<div style="margin-top:9px;display:flex;gap:6px">
<div style="height:26px;border-radius:8px;padding:0 9px;background:${accSoft};box-shadow:inset 0 0 0 1px ${t.accBorder};display:flex;align-items:center;font:500 11.5px/1 ${ui};color:${acc};white-space:nowrap;transition:background .13s ease" style-hover="background:${t.hov2}">👀 3</div>
<div style="height:26px;border-radius:8px;padding:0 9px;background:${hov};display:flex;align-items:center;font:500 11.5px/1 ${ui};color:${dim};transition:background .13s ease" style-hover="background:${t.hov2}">+</div>
</div>`;
  const threadFooter = `<div style="margin-top:10px;display:flex;align-items:center;gap:8px;font:400 12px/1 ${ui};color:${acc}"><div style="display:flex;transition:gap .34s cubic-bezier(.22,1.7,.5,1)" style-hover="gap:9px"><div style="width:19px;height:19px;border-radius:6px;background:${t.dv};box-shadow:0 0 0 2px ${bg}"></div><div style="width:19px;height:19px;border-radius:6px;background:${t.mw};box-shadow:0 0 0 2px ${bg};margin-left:-5px;position:relative;z-index:0;transition:transform .24s cubic-bezier(.34,1.56,.64,1),margin .16s ease" style-hover="transform:scale(1.24) translateY(-4px);z-index:3"></div></div>6 replies<span style="color:${dim}">Last reply 2m ago</span><span style="height:24px;border-radius:7px;padding:0 9px;background:${hov};color:${ink};display:flex;align-items:center;font:500 11px/1 ${ui};transition:background .13s ease" style-hover="background:${t.hov2}">Follow</span></div>`;
  const urgent = `<span style="font:600 9.5px/1 ${ui};letter-spacing:.07em;text-transform:uppercase;color:${alert};background:${t.alertSoft};padding:3px 5px;border-radius:4px">urgent</span>`;

  const messages = `<div style="flex:1;overflow:hidden;padding:14px 18px 6px;display:flex;flex-direction:column;justify-content:flex-end;gap:14px">
<div style="display:flex;align-items:center;gap:12px"><div style="flex:1;height:1px;background:${line}"></div><div style="font:500 11px/1 ${ui};color:${dim}">Today</div><div style="flex:1;height:1px;background:${line}"></div></div>
${msg('JK', t.jk, 'online', 'Jules Kaur', '09:42', bodyText(`Queue depth on <span style="font:450 ${t.body - 1}px/1 ${mono};background:${hov};padding:2px 5px;border-radius:5px">checkout-worker</span> has been climbing since the 09:10 deploy.`) + gutterLine('09:43', `Not paging yet, but it isn't draining either.`) + gutterLine(null, 'Anyone recognise this shape?'))}
${msg('DM', t.dv, 'away', 'Dev Mehta', '09:44', bodyText(`That deploy included the retry change. I'd bet the backoff is too aggressive. <span style="display:inline-flex;align-items:center;gap:3px;font:400 11px/1 ${ui};color:${dim};font-style:italic"><svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round"><path d="M4 20h4l11-11-4-4L4 16z"/></svg>Edited</span>`) + code + reactions, `<span style="font:400 12px/1 ${ui}">🎧</span>`, true)}
<div style="display:flex;align-items:center;gap:10px"><div style="flex:1;height:1px;background:${alert}"></div><div style="font:600 10px/1 ${ui};letter-spacing:.09em;text-transform:uppercase;color:${alert}">New messages</div></div>
${msg('MW', t.mw, 'offline', 'Mara Wolde', '09:45', bodyText(`<span style="color:${acc};border-radius:4px;padding:1px 2px;transition:background .13s ease" style-hover="background:${accSoft}">#inc-1904</span> in March had exactly this shape — we capped <span style="font:450 ${t.body - 1}px/1 ${mono};background:${hov};padding:2px 5px;border-radius:5px">max_attempts</span> at 5 and it settled.`))}
${msg('JK', t.jk, 'online', 'Jules Kaur', '09:47', bodyText(`<span style="background:${accSoft};color:${acc};padding:1px 4px;border-radius:4px;font-weight:500;transition:background .13s ease,color .13s ease" style-hover="background:${acc};color:${accInk}">@dev</span> roll back to the 08:50 build, I'll take comms in <span style="color:${acc};border-radius:4px;padding:1px 3px;transition:background .13s ease" style-hover="background:${accSoft}">~inc-2211-checkout</span>.`) + threadFooter, urgent)}
</div>`;

  const fmt = (inner, extra) => `<div style="width:28px;height:28px;border-radius:8px;display:flex;align-items:center;justify-content:center;color:${dim}${extra || ''};transition:background .13s ease" style-hover="background:${hov}">${inner}</div>`;
  const composer = `<div style="padding:0 18px 6px;display:flex;align-items:center;gap:9px;font:400 12px/1 ${ui};color:${dim}"><div style="display:flex;gap:3px"><div style="width:5px;height:5px;border-radius:4px;background:${t.dv}"></div><div style="width:5px;height:5px;border-radius:4px;background:${dim}"></div><div style="width:5px;height:5px;border-radius:4px;background:${line}"></div></div>Dev Mehta is typing…</div>
<div style="padding:0 18px 18px">
<div style="border:1px solid ${t.inputLine};border-radius:${R + 3}px;background:${t.inputBg}">
<div style="padding:12px 14px 4px;font:400 ${t.body}px/1.5 ${ui};color:${dim}">Message #eng-platform</div>
<div style="display:flex;align-items:center;gap:2px;padding:4px 10px 9px">
${fmt('B', `;font:700 14px/1 ${ui}`)}
${fmt('I', `;font:italic 400 15px/1 ${disp}`)}
${fmt('S', `;font:400 14px/1 ${ui};text-decoration:line-through`)}
<div style="width:1px;height:18px;margin:0 5px;background:${line}"></div>
${fmt(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M21.5 11.5l-8.7 8.7a5 5 0 0 1-7-7l8-8a3.3 3.3 0 0 1 4.7 4.7l-8 8a1.6 1.6 0 0 1-2.3-2.3l7.3-7.3"/></svg>`)}
${fmt('&lt;/&gt;', `;font:450 12px/1 ${mono}`)}
${fmt(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M5 5v14"/><path d="M10 8h9M10 12h9M10 16h5"/></svg>`)}
${fmt(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M9 6h11M9 12h11M9 18h11"/><circle cx="4.5" cy="6" r="1.2"/><circle cx="4.5" cy="12" r="1.2"/><circle cx="4.5" cy="18" r="1.2"/></svg>`)}
<div style="width:1px;height:18px;margin:0 5px;background:${line}"></div>
${fmt('@', `;font:400 14px/1 ${ui}`)}
${fmt(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><circle cx="12" cy="12" r="8.5"/><path d="M9 14.5a4 4 0 0 0 6 0M9.3 9.5v.4M14.7 9.5v.4"/></svg>`)}
<div style="margin-left:auto;display:flex;align-items:center;gap:8px">
<div style="height:28px;border-radius:8px;padding:0 10px;background:${hov};color:${ink};display:flex;align-items:center;gap:6px;font:500 11.5px/1 ${ui};transition:background .13s ease" style-hover="background:${t.hov2}"><svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M12 8v4l3 2"/><circle cx="12" cy="12" r="8.5"/></svg>Schedule</div>
<div style="width:30px;height:30px;border-radius:${R}px;background:${acc};color:${accInk};display:flex;align-items:center;justify-content:center;transition:background .13s ease,transform .13s ease" style-hover="background:${t.accHov};transform:scale(1.06)"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h13M12 5l7 7-7 7"/></svg></div>
</div>
</div>
</div>
</div>`;

  // ---------- thread pane ----------
  const reply = (init, col, name, time, txt) => `<div style="display:flex;gap:10px">
${av(init, col, 26, t.avR - 2, null, t.sideBg, '#fff')}
<div style="min-width:0"><div style="display:flex;align-items:baseline;gap:7px"><span style="font:600 13.5px/1 ${ui};color:${ink}">${name}</span><span style="font:400 11px/1 ${mono};color:${dim}">${time}</span></div><div style="margin-top:5px;font:400 ${t.body}px/1.55 ${ui};color:${t.threadInk}">${txt}</div></div>
</div>`;
  const thread = `<div style="width:334px;flex:none;background:${t.sideBg};border-left:1px solid ${line};display:flex;flex-direction:column">
<div style="height:56px;flex:none;padding:0 16px;border-bottom:1px solid ${line};display:flex;align-items:center;gap:10px">
<div><div style="font:600 13.5px/1 ${ui};color:${ink}">Thread</div><div style="margin-top:4px;font:400 11px/1 ${ui};color:${dim}">#eng-platform · 6 replies</div></div>
<div style="margin-left:auto;height:26px;border-radius:8px;padding:0 10px;background:${accSoft};box-shadow:inset 0 0 0 1px ${t.accBorder};color:${acc};display:flex;align-items:center;font:500 11.5px/1 ${ui}">Following</div>
${iconBtn(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M4 10V4h6M20 14v6h-6M4 4l6 6M20 20l-6-6"/></svg>`)}
${iconBtn(`<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>`)}
</div>
<div style="flex:1;overflow:hidden;padding:14px 16px 8px;display:flex;flex-direction:column;gap:14px">
<div style="padding-bottom:13px;border-bottom:1px solid ${line}">
<div style="display:flex;align-items:center;gap:9px">${av('JK', t.jk, 26, t.avR - 2, null, t.sideBg, '#fff')}<span style="font:600 13.5px/1 ${ui};color:${ink}">Jules Kaur</span><span style="font:400 11px/1 ${mono};color:${dim}">09:47</span></div>
<div style="margin-top:7px;font:400 ${t.body}px/1.55 ${ui};color:${t.threadInk}">@dev roll back to the 08:50 build, I'll take comms in ~inc-2211-checkout.</div>
</div>
${reply('DM', t.dv, 'Dev Mehta', '09:49', 'Rolling back now — queue down 12% already.')}
${reply('MW', t.mw, 'Mara Wolde', '09:51', 'Confirmed from the dashboard, drain rate is back to normal.')}
${reply('JK', t.jk, 'Jules Kaur', '09:52', `Holding SEV2 until it's flat for 15 minutes.`)}
${reply('PR', t.pr, 'Priya Raman', '09:54', `I'll take the write-up once it's closed.`)}
</div>
<div style="padding:8px 14px 18px">
<div style="border:1px solid ${t.inputLine};border-radius:${R + 3}px;background:${t.inputBg};padding:11px 13px;display:flex;align-items:center;gap:10px">
<span style="font:400 ${t.body}px/1 ${ui};color:${dim}">Reply in thread…</span>
<div style="margin-left:auto;width:26px;height:26px;border-radius:8px;background:${hov};color:${ink};display:flex;align-items:center;justify-content:center"><svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h13M12 5l7 7-7 7"/></svg></div>
</div>
<div style="margin-top:9px;display:flex;align-items:center;gap:8px;font:400 11px/1 ${ui};color:${dim}"><div style="width:26px;height:14px;border-radius:8px;background:${accSoft};position:relative"><div style="position:absolute;top:2px;right:2px;width:10px;height:10px;border-radius:50%;background:${acc}"></div></div>Also send to #eng-platform</div>
</div>
</div>`;

  return `<div style="width:1240px;height:843px;border-radius:14px;overflow:hidden;display:flex;flex-direction:column;background:${bg};box-shadow:0 0 0 1px ${t.cardLine},0 24px 60px ${t.cardShadow};color:${ink};font-family:${ui}">${titleBar}
<div style="flex:1;min-height:0;display:flex;background:${bg}">
${sidebar}
<div style="flex:1;min-width:0;display:flex;flex-direction:column;background:${t.mainBg}">
${chanHeader}
${messages}
${composer}
</div>
${thread}
</div>
</div>`;
};

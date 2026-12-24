(() => {
  const I = window.KeynestIcons;
  const D = window.KeynestData;

  const state = {
    tab: 'home',
    vaultFilter: 'all',
    vaultQuery: '',
    selectedEntryId: null,
    toolboxCategory: 'all',
    toolboxQuery: '',
    selectedToolId: null,
    biometric: true,
    privacySwitcher: true,
    autoLock: '5 minutes'
  };

  const navItems = [
    { id: 'home', label: 'Home', icon: I.home },
    { id: 'vault', label: 'Vault', icon: I.vault },
    { id: 'identity', label: 'Identity', icon: I.identity },
    { id: 'toolbox', label: 'Toolbox', icon: I.toolbox },
    { id: 'settings', label: 'Settings', icon: I.settings }
  ];

  const headerEl = document.getElementById('androidHeader');
  const bodyEl = document.getElementById('androidBody');
  const navEl = document.getElementById('androidNav');
  const fabEl = document.getElementById('androidFab');
  const dialog = document.getElementById('androidDialog');

  fabEl.innerHTML = I.key;
  fabEl.addEventListener('click', openPasswordGenerator);

  function toast(msg) {
    const region = document.getElementById('androidToastRegion');
    const el = document.createElement('div');
    el.className = 'kn-toast';
    el.innerHTML = `<span style="color:var(--accent-primary);display:flex;">${I.check}</span><span>${msg}</span>`;
    region.appendChild(el);
    setTimeout(() => el.remove(), 2100);
  }

  function playIntro() {
    const intro = document.getElementById('androidIntro');
    intro.classList.remove('is-hidden');
    setTimeout(() => intro.classList.add('is-hidden'), 650);
  }

  document.getElementById('replayIntroBtn').addEventListener('click', playIntro);
  document.getElementById('togglePrivacyBtn').addEventListener('click', () => {
    document.getElementById('androidPrivacy').classList.toggle('is-hidden');
  });
  document.getElementById('resumeAppBtn').addEventListener('click', () => {
    document.getElementById('androidPrivacy').classList.add('is-hidden');
  });

  function renderNav() {
    navEl.innerHTML = navItems.map(item => `
      <button type="button" class="android-nav__item ${state.tab === item.id ? 'is-active' : ''}" data-tab="${item.id}">
        <span class="android-nav__pill">${item.icon}</span>
        <span>${item.label}</span>
      </button>
    `).join('');

    navEl.querySelectorAll('[data-tab]').forEach(btn => {
      btn.addEventListener('click', () => {
        state.tab = btn.dataset.tab;
        state.selectedEntryId = null;
        state.selectedToolId = null;
        render();
      });
    });
  }

  function renderHeader() {
    if (state.tab === 'vault' && state.selectedEntryId) {
      const entry = D.vaultEntries.find(e => e.id === state.selectedEntryId);
      headerEl.innerHTML = `
        <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="backToVaultBtn" aria-label="Back to Vault">${I.back}</button>
        <h1 class="android-header__title" style="flex:1;margin-left:6px;">${entry.title}</h1>
        <span class="kn-badge kn-badge--ice">${entry.type}</span>
      `;
      document.getElementById('backToVaultBtn').addEventListener('click', () => {
        state.selectedEntryId = null;
        render();
      });
      return;
    }

    if (state.tab === 'toolbox' && state.selectedToolId) {
      headerEl.innerHTML = `
        <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="backToToolsBtn" aria-label="Back to Toolbox">${I.back}</button>
        <h1 class="android-header__title" style="flex:1;margin-left:6px;">Utility</h1>
        <span class="kn-badge">Offline</span>
      `;
      document.getElementById('backToToolsBtn').addEventListener('click', () => {
        state.selectedToolId = null;
        render();
      });
      return;
    }

    const titles = {
      home: 'Keynest',
      vault: 'Vault',
      identity: 'Identity Center',
      toolbox: 'Toolbox',
      settings: 'Settings & Security'
    };

    headerEl.innerHTML = `
      <div style="display:flex;align-items:center;gap:10px;">
        ${state.tab === 'home' ? `<img src="../../assets/branding/keynest-logo.svg" alt="" width="24" height="24" />` : ''}
        <h1 class="android-header__title">${titles[state.tab]}</h1>
      </div>
      <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="lockQuickBtn" aria-label="Lock vault">${I.lock}</button>
    `;
    document.getElementById('lockQuickBtn').addEventListener('click', confirmLockVault);
  }

  function renderHome() {
    const recent = D.vaultEntries.slice(0, 3);
    bodyEl.innerHTML = `
      <div class="view-enter">
        <div class="kn-card" style="display:flex;align-items:center;justify-content:space-between;gap:12px;">
          <div>
            <div style="font-size:var(--text-xs);color:var(--text-secondary);">Security Overview</div>
            <div style="font-size:var(--text-xl);font-weight:600;margin-top:2px;">96% Protected</div>
            <div style="font-size:var(--text-xs);color:var(--text-secondary);margin-top:4px;">Vault encrypted • 1 identity reminder</div>
          </div>
          <span class="kn-badge kn-badge--success">${I.shield} Healthy</span>
        </div>

        <div class="m-section-label">Quick Actions</div>
        <div class="m-quick-grid">
          <button type="button" class="m-quick-btn" id="qaGenBtn">${I.key}<span>Generator</span></button>
          <button type="button" class="m-quick-btn" id="qaVaultBtn">${I.vault}<span>Open Vault</span></button>
          <button type="button" class="m-quick-btn" id="qaToolsBtn">${I.toolbox}<span>Toolbox</span></button>
        </div>

        <div class="m-section-label">Recently Accessed</div>
        <div class="m-list">
          ${recent.map(e => `
            <div class="kn-card kn-card--interactive m-entry" data-open-entry="${e.id}">
              <div class="m-avatar">${e.title.slice(0, 2).toUpperCase()}</div>
              <div style="flex:1;min-width:0;">
                <div style="font-size:var(--text-sm);font-weight:600;">${e.title}</div>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${e.username}</div>
              </div>
              <span style="color:var(--text-muted);">${I.chevronRight}</span>
            </div>
          `).join('')}
        </div>

        <div class="m-section-label">Reminders &amp; Status</div>
        <div class="kn-card" style="display:flex;flex-direction:column;gap:10px;">
          <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;">
            <span style="font-size:var(--text-sm);font-weight:500;">Cloud Infrastructure Backup Codes</span>
            <span class="kn-badge kn-badge--warning">Action</span>
          </div>
          <div style="font-size:var(--text-xs);color:var(--text-secondary);">No backup codes saved for ops@keynest.dev.</div>
          <div style="display:flex;align-items:center;justify-content:space-between;padding-top:8px;border-top:1px solid var(--border-subtle);font-size:var(--text-xs);color:var(--text-secondary);">
            <span>Local Backup: Today, 18:40</span>
            <span style="color:var(--status-success);">2 Devices Synced</span>
          </div>
        </div>
      </div>
    `;

    document.getElementById('qaGenBtn').addEventListener('click', openPasswordGenerator);
    document.getElementById('qaVaultBtn').addEventListener('click', () => { state.tab = 'vault'; render(); });
    document.getElementById('qaToolsBtn').addEventListener('click', () => { state.tab = 'toolbox'; render(); });
    bodyEl.querySelectorAll('[data-open-entry]').forEach(el => {
      el.addEventListener('click', () => {
        state.tab = 'vault';
        state.selectedEntryId = el.dataset.openEntry;
        render();
      });
    });
  }

  function renderVault() {
    if (state.selectedEntryId) {
      const entry = D.vaultEntries.find(e => e.id === state.selectedEntryId);
      bodyEl.innerHTML = `
        <div class="view-enter" style="display:flex;flex-direction:column;gap:12px;">
          <div class="kn-card" style="display:flex;flex-direction:column;gap:12px;">
            <div>
              <div style="font-size:var(--text-xs);color:var(--text-muted);">Username / Identifier</div>
              <div style="display:flex;align-items:center;justify-content:space-between;margin-top:4px;">
                <span style="font-size:var(--text-sm);font-weight:500;">${entry.username}</span>
                <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" data-copy="${entry.username}" aria-label="Copy username">${I.copy}</button>
              </div>
            </div>

            <div>
              <div style="font-size:var(--text-xs);color:var(--text-muted);margin-bottom:6px;">Secret (Masked by default)</div>
              <div class="kn-secret-box">
                <span class="kn-secret-box__value is-masked" id="detailSecret">••••••••••••••••</span>
                <div class="kn-secret-box__actions">
                  <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="detailRevealBtn" aria-label="Reveal secret">${I.eye}</button>
                  <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" data-copy="${entry.secret}" aria-label="Copy secret">${I.copy}</button>
                </div>
              </div>
            </div>

            ${entry.totp ? `
              <div>
                <div style="font-size:var(--text-xs);color:var(--text-muted);">2FA Verification Code</div>
                <div style="display:flex;align-items:center;justify-content:space-between;margin-top:4px;">
                  <span style="font-family:var(--font-mono);font-size:var(--text-lg);color:var(--accent-primary);font-weight:600;">${entry.totp}</span>
                  <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" data-copy="${entry.totp.replace(/\s/g, '')}" aria-label="Copy TOTP">${I.copy}</button>
                </div>
              </div>
            ` : ''}
          </div>

          <div class="kn-card" style="display:flex;flex-direction:column;gap:8px;">
            <div style="font-size:var(--text-xs);color:var(--text-muted);">Notes &amp; Metadata</div>
            <div style="font-size:var(--text-sm);color:var(--text-secondary);line-height:1.5;">${entry.notes}</div>
            <div style="display:flex;flex-wrap:wrap;gap:6px;margin-top:4px;">
              <span class="kn-badge">Folder: ${entry.folder}</span>
              ${entry.tags.map(t => `<span class="kn-badge kn-badge--ice">${t}</span>`).join('')}
            </div>
          </div>
        </div>
      `;

      let shown = false;
      const secretEl = document.getElementById('detailSecret');
      const revBtn = document.getElementById('detailRevealBtn');
      revBtn.addEventListener('click', () => {
        shown = !shown;
        secretEl.textContent = shown ? entry.secret : '••••••••••••••••';
        secretEl.classList.toggle('is-masked', !shown);
        revBtn.innerHTML = shown ? I.eyeOff : I.eye;
      });
      bodyEl.querySelectorAll('[data-copy]').forEach(btn => {
        btn.addEventListener('click', () => {
          navigator.clipboard?.writeText(btn.dataset.copy).catch(() => {});
          toast('Copied to clipboard');
        });
      });
      return;
    }

    const filters = [
      { id: 'all', label: 'All' },
      { id: 'fav', label: 'Favourites' },
      { id: 'password', label: 'Passwords' },
      { id: 'note', label: 'Notes' },
      { id: 'recovery', label: 'Recovery' },
      { id: 'identity', label: 'Identity' }
    ];

    const q = state.vaultQuery.trim().toLowerCase();
    const list = D.vaultEntries.filter(e => {
      const matchFilter = state.vaultFilter === 'all'
        ? true
        : state.vaultFilter === 'fav'
          ? e.favourite
          : e.type === state.vaultFilter;
      const matchQuery = !q || e.title.toLowerCase().includes(q) || e.username.toLowerCase().includes(q) || e.folder.toLowerCase().includes(q);
      return matchFilter && matchQuery;
    });

    bodyEl.innerHTML = `
      <div class="view-enter" style="display:flex;flex-direction:column;gap:12px;">
        <div class="kn-input-wrap">
          <span class="kn-input-icon">${I.search}</span>
          <input type="search" class="kn-input kn-input--with-icon" id="vaultSearchInput" placeholder="Search passwords, notes, codes…" value="${state.vaultQuery}" aria-label="Search vault" />
        </div>

        <div class="chip-scroll">
          ${filters.map(f => `<button type="button" class="kn-chip ${state.vaultFilter === f.id ? 'is-active' : ''}" data-vfilter="${f.id}">${f.label}</button>`).join('')}
        </div>

        <div class="m-list">
          ${list.length ? list.map(e => `
            <div class="kn-card kn-card--interactive m-entry" data-entry-id="${e.id}">
              <div class="m-avatar">${e.title.slice(0, 2).toUpperCase()}</div>
              <div style="flex:1;min-width:0;">
                <div style="display:flex;align-items:center;gap:6px;">
                  <span style="font-size:var(--text-sm);font-weight:600;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${e.title}</span>
                  ${e.favourite ? `<span style="color:var(--accent-primary);display:flex;">${I.star}</span>` : ''}
                </div>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${e.username} • ${e.folder}</div>
              </div>
              <span style="color:var(--text-muted);">${I.chevronRight}</span>
            </div>
          `).join('') : `<div class="kn-card" style="text-align:center;color:var(--text-secondary);font-size:var(--text-sm);">No matching vault entries.</div>`}
        </div>
      </div>
    `;

    const searchInput = document.getElementById('vaultSearchInput');
    searchInput.addEventListener('input', (ev) => {
      state.vaultQuery = ev.target.value;
      renderVault();
      const next = document.getElementById('vaultSearchInput');
      next.focus();
      next.setSelectionRange(next.value.length, next.value.length);
    });

    bodyEl.querySelectorAll('[data-vfilter]').forEach(btn => {
      btn.addEventListener('click', () => {
        state.vaultFilter = btn.dataset.vfilter;
        renderVault();
      });
    });

    bodyEl.querySelectorAll('[data-entry-id]').forEach(card => {
      card.addEventListener('click', () => {
        state.selectedEntryId = card.dataset.entryId;
        render();
      });
    });
  }

  function renderIdentity() {
    bodyEl.innerHTML = `
      <div class="view-enter m-list">
        ${D.identities.map(id => `
          <div class="kn-card" style="display:flex;flex-direction:column;gap:10px;">
            <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;">
              <div>
                <div style="font-size:var(--text-base);font-weight:600;">${id.name}</div>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);">${id.email}</div>
              </div>
              <span class="kn-badge ${id.status === 'secure' ? 'kn-badge--success' : 'kn-badge--warning'}">${id.statusLabel}</span>
            </div>
            <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;font-size:var(--text-xs);padding-top:8px;border-top:1px solid var(--border-subtle);">
              <div><span style="color:var(--text-muted);">2FA:</span> ${id.twoFactor}</div>
              <div><span style="color:var(--text-muted);">Backup Codes:</span> ${id.backupCodesCount}</div>
              <div><span style="color:var(--text-muted);">Recovery:</span> ${id.recoveryMethod}</div>
              <div><span style="color:var(--text-muted);">Plan:</span> ${id.subscription}</div>
            </div>
            <div style="display:flex;flex-wrap:wrap;gap:6px;">
              ${id.linkedEntries.map(le => `<span class="kn-badge kn-badge--ice">${le}</span>`).join('')}
            </div>
          </div>
        `).join('')}
      </div>
    `;
  }

  function renderToolbox() {
    if (state.selectedToolId) {
      renderToolRunner(state.selectedToolId);
      return;
    }

    const q = state.toolboxQuery.trim().toLowerCase();
    const cats = D.toolboxCategories;
    const tools = cats
      .filter(c => state.toolboxCategory === 'all' || c.id === state.toolboxCategory)
      .flatMap(c => c.tools.map(t => ({ ...t, category: c.name })))
      .filter(t => !q || t.name.toLowerCase().includes(q) || t.desc.toLowerCase().includes(q));

    bodyEl.innerHTML = `
      <div class="view-enter" style="display:flex;flex-direction:column;gap:12px;">
        <div class="kn-input-wrap">
          <span class="kn-input-icon">${I.search}</span>
          <input type="search" class="kn-input kn-input--with-icon" id="toolSearchInput" placeholder="Search utilities…" value="${state.toolboxQuery}" aria-label="Search utilities" />
        </div>

        <div class="chip-scroll">
          <button type="button" class="kn-chip ${state.toolboxCategory === 'all' ? 'is-active' : ''}" data-tcat="all">All</button>
          ${cats.map(c => `<button type="button" class="kn-chip ${state.toolboxCategory === c.id ? 'is-active' : ''}" data-tcat="${c.id}">${c.name}</button>`).join('')}
        </div>

        <div class="m-list">
          ${tools.map(t => `
            <div class="kn-card kn-card--interactive" data-tool-id="${t.id}" style="display:flex;align-items:center;justify-content:space-between;gap:12px;">
              <div>
                <div style="font-size:var(--text-sm);font-weight:600;">${t.name}</div>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);margin-top:2px;">${t.desc}</div>
              </div>
              <span style="color:var(--text-muted);">${I.chevronRight}</span>
            </div>
          `).join('')}
        </div>
      </div>
    `;

    const inp = document.getElementById('toolSearchInput');
    inp.addEventListener('input', ev => {
      state.toolboxQuery = ev.target.value;
      renderToolbox();
      const next = document.getElementById('toolSearchInput');
      next.focus();
      next.setSelectionRange(next.value.length, next.value.length);
    });

    bodyEl.querySelectorAll('[data-tcat]').forEach(btn => {
      btn.addEventListener('click', () => {
        state.toolboxCategory = btn.dataset.tcat;
        renderToolbox();
      });
    });

    bodyEl.querySelectorAll('[data-tool-id]').forEach(card => {
      card.addEventListener('click', () => {
        state.selectedToolId = card.dataset.toolId;
        render();
      });
    });
  }

  function renderToolRunner(toolId) {
    const tool = D.toolboxCategories.flatMap(c => c.tools).find(t => t.id === toolId);
    bodyEl.innerHTML = `
      <div class="view-enter kn-card" style="display:flex;flex-direction:column;gap:12px;">
        <div style="font-size:var(--text-base);font-weight:600;">${tool.name}</div>
        <div style="font-size:var(--text-xs);color:var(--text-secondary);">${tool.desc}</div>
        <textarea class="kn-input" id="toolInput" rows="3" placeholder="Enter text or payload…">Keynest-2026-Local-Vault</textarea>
        <button type="button" class="kn-btn kn-btn--primary" id="runToolBtn">Run Utility</button>
        <div class="kn-secret-box">
          <span class="kn-secret-box__value" id="toolOutput" style="white-space:normal;overflow-wrap:anywhere;">Tap Run Utility to compute locally</span>
          <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="copyToolOut" aria-label="Copy output">${I.copy}</button>
        </div>
      </div>
    `;

    document.getElementById('runToolBtn').addEventListener('click', async () => {
      const val = document.getElementById('toolInput').value;
      const out = document.getElementById('toolOutput');
      if (toolId === 'pw-analyzer') {
        const res = D.estimateEntropy(val);
        out.textContent = `${res.label} — ${res.bits} bits of entropy`;
      } else if (toolId === 'base64') {
        out.textContent = btoa(unescape(encodeURIComponent(val)));
      } else if (toolId === 'uuid-gen') {
        out.textContent = crypto.randomUUID();
      } else if (toolId === 'hash-gen') {
        const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(val));
        out.textContent = Array.from(new Uint8Array(buf)).map(b => b.toString(16).padStart(2, '0')).join('');
      } else {
        out.textContent = val.split('?')[0];
      }
      toast('Computed locally');
    });

    document.getElementById('copyToolOut').addEventListener('click', () => {
      const txt = document.getElementById('toolOutput').textContent;
      navigator.clipboard?.writeText(txt).catch(() => {});
      toast('Output copied');
    });
  }

  function renderSettings() {
    bodyEl.innerHTML = `
      <div class="view-enter" style="display:flex;flex-direction:column;gap:12px;">
        <div class="m-section-label" style="margin-top:0;">Security &amp; Unlock</div>
        <div class="kn-card" style="display:flex;flex-direction:column;gap:14px;">
          <div style="display:flex;align-items:center;justify-content:space-between;">
            <div>
              <div style="font-size:var(--text-sm);font-weight:500;">Biometric Unlock</div>
              <div style="font-size:var(--text-xs);color:var(--text-secondary);">Use fingerprint or face unlock</div>
            </div>
            <button type="button" class="kn-switch" role="switch" aria-checked="${state.biometric}" id="swBio"><span class="kn-switch__thumb"></span></button>
          </div>
          <div style="display:flex;align-items:center;justify-content:space-between;padding-top:10px;border-top:1px solid var(--border-subtle);">
            <div>
              <div style="font-size:var(--text-sm);font-weight:500;">Hide in App Switcher</div>
              <div style="font-size:var(--text-xs);color:var(--text-secondary);">Mask screen in Android recents</div>
            </div>
            <button type="button" class="kn-switch" role="switch" aria-checked="${state.privacySwitcher}" id="swPriv"><span class="kn-switch__thumb"></span></button>
          </div>
          <div style="display:flex;align-items:center;justify-content:space-between;padding-top:10px;border-top:1px solid var(--border-subtle);">
            <span style="font-size:var(--text-sm);">Auto-lock Timer</span>
            <span class="kn-badge kn-badge--ice">${state.autoLock}</span>
          </div>
        </div>

        <div class="m-section-label">Vault &amp; Devices</div>
        <div class="kn-card" style="display:flex;flex-direction:column;gap:10px;">
          <div style="display:flex;justify-content:space-between;font-size:var(--text-sm);"><span>Appearance</span><span style="color:var(--text-secondary);">Dark-first (System)</span></div>
          <div style="display:flex;justify-content:space-between;font-size:var(--text-sm);"><span>Backup &amp; Restore</span><span style="color:var(--text-secondary);">Encrypted Local</span></div>
          <div style="display:flex;justify-content:space-between;font-size:var(--text-sm);"><span>Connected Devices</span><span style="color:var(--text-secondary);">Pixel 9 Pro, Windows PC</span></div>
          <div style="display:flex;justify-content:space-between;font-size:var(--text-sm);"><span>Version</span><span style="color:var(--text-secondary);">Keynest 1.0.0</span></div>
        </div>

        <button type="button" class="kn-btn kn-btn--danger" id="lockVaultSettingsBtn">Lock Vault Immediately</button>
      </div>
    `;

    document.getElementById('swBio').addEventListener('click', (e) => {
      state.biometric = !state.biometric;
      e.currentTarget.setAttribute('aria-checked', String(state.biometric));
      toast(state.biometric ? 'Biometric unlock enabled' : 'Biometric unlock disabled');
    });
    document.getElementById('swPriv').addEventListener('click', (e) => {
      state.privacySwitcher = !state.privacySwitcher;
      e.currentTarget.setAttribute('aria-checked', String(state.privacySwitcher));
      toast('App switcher privacy updated');
    });
    document.getElementById('lockVaultSettingsBtn').addEventListener('click', confirmLockVault);
  }

  function openPasswordGenerator() {
    let pw = D.generatePassword(18, true, true, true);
    document.getElementById('androidDialogTitle').textContent = 'Password Generator';
    document.getElementById('androidDialogBody').innerHTML = `
      <div class="kn-secret-box" style="margin-bottom:12px;">
        <span class="kn-secret-box__value" id="genPwVal">${pw}</span>
        <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="regenPwBtn" aria-label="Regenerate">${I.refresh}</button>
      </div>
      <div style="font-size:var(--text-xs);color:var(--text-secondary);">18 characters • Uppercase, numbers &amp; symbols</div>
    `;
    document.getElementById('androidDialogActions').innerHTML = `
      <button type="submit" value="cancel" class="kn-btn kn-btn--secondary">Close</button>
      <button type="submit" value="copy" class="kn-btn kn-btn--primary" autofocus>Copy Password</button>
    `;
    document.getElementById('regenPwBtn').addEventListener('click', () => {
      pw = D.generatePassword(18, true, true, true);
      document.getElementById('genPwVal').textContent = pw;
    });
    dialog.showModal();
  }

  function confirmLockVault() {
    document.getElementById('androidDialogTitle').textContent = 'Lock Vault Now?';
    document.getElementById('androidDialogBody').innerHTML = `
      <p class="kn-dialog__desc">All revealed secrets will be cleared from memory and biometric or master password unlock will be required.</p>
    `;
    document.getElementById('androidDialogActions').innerHTML = `
      <button type="submit" value="cancel" class="kn-btn kn-btn--secondary" autofocus>Cancel</button>
      <button type="submit" value="lock" class="kn-btn kn-btn--danger">Lock Vault</button>
    `;
    dialog.showModal();
  }

  dialog.addEventListener('close', () => {
    if (dialog.returnValue === 'copy') {
      const txt = document.getElementById('genPwVal')?.textContent || '';
      navigator.clipboard?.writeText(txt).catch(() => {});
      toast('Generated password copied');
    } else if (dialog.returnValue === 'lock') {
      toast('Vault locked securely');
    }
    dialog.returnValue = '';
  });

  function render() {
    renderNav();
    renderHeader();
    fabEl.style.display = state.tab === 'vault' || state.tab === 'home' ? 'flex' : 'none';
    if (state.tab === 'home') renderHome();
    else if (state.tab === 'vault') renderVault();
    else if (state.tab === 'identity') renderIdentity();
    else if (state.tab === 'toolbox') renderToolbox();
    else renderSettings();
  }

  render();
  playIntro();
})();

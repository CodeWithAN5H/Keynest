(() => {
  const I = window.KeynestIcons;
  const D = window.KeynestData;

  const state = {
    section: 'home',
    vaultFilter: 'all',
    vaultQuery: '',
    selectedEntryId: D.vaultEntries[0].id,
    revealed: false,
    toolCategory: 'all',
    selectedToolId: 'pw-analyzer',
    biometric: true,
    privacyBlur: true
  };

  const navItems = [
    { id: 'home', label: 'Home', icon: I.home },
    { id: 'vault', label: 'Vault', icon: I.vault },
    { id: 'identity', label: 'Identity Center', icon: I.identity },
    { id: 'toolbox', label: 'Toolbox', icon: I.toolbox },
    { id: 'settings', label: 'Settings & Security', icon: I.settings }
  ];

  const navEl = document.getElementById('winNav');
  const contentEl = document.getElementById('winContent');
  const dialog = document.getElementById('winDialog');

  document.getElementById('globalSearchIcon').innerHTML = I.search;

  function toast(msg) {
    const region = document.getElementById('winToastRegion');
    const el = document.createElement('div');
    el.className = 'kn-toast';
    el.innerHTML = `<span style="color:var(--accent-primary);display:flex;">${I.check}</span><span>${msg}</span>`;
    region.appendChild(el);
    setTimeout(() => el.remove(), 2200);
  }

  function playIntro() {
    const el = document.getElementById('winIntro');
    el.classList.remove('is-hidden');
    setTimeout(() => el.classList.add('is-hidden'), 600);
  }

  document.getElementById('winReplayIntroBtn').addEventListener('click', playIntro);
  document.getElementById('winPrivacyBtn').addEventListener('click', () => {
    document.getElementById('winPrivacy').classList.toggle('is-hidden');
  });
  document.getElementById('winResumeBtn').addEventListener('click', () => {
    document.getElementById('winPrivacy').classList.add('is-hidden');
  });
  document.getElementById('winGenBtn').addEventListener('click', openPasswordGenerator);

  document.addEventListener('keydown', (e) => {
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
      e.preventDefault();
      document.getElementById('globalSearch').focus();
    }
  });

  document.getElementById('globalSearch').addEventListener('input', (e) => {
    state.vaultQuery = e.target.value;
    if (state.section !== 'vault') state.section = 'vault';
    render();
  });

  function renderNav() {
    navEl.innerHTML = navItems.map(item => `
      <button type="button" class="win-nav__item ${state.section === item.id ? 'is-active' : ''}" data-sec="${item.id}">
        <span style="display:flex;">${item.icon}</span>
        <span class="win-nav__label">${item.label}</span>
      </button>
    `).join('');

    navEl.querySelectorAll('[data-sec]').forEach(btn => {
      btn.addEventListener('click', () => {
        state.section = btn.dataset.sec;
        state.revealed = false;
        render();
      });
    });
  }

  function renderHome() {
    contentEl.innerHTML = `
      <div class="win-view-in">
        <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:20px;">
          <div>
            <h1 style="margin:0;font-size:var(--text-2xl);font-weight:600;letter-spacing:-0.02em;">Welcome back, Alex</h1>
            <p style="margin:4px 0 0;font-size:var(--text-sm);color:var(--text-secondary);">Your local vault is encrypted and synchronized across 2 trusted devices.</p>
          </div>
          <span class="kn-badge kn-badge--success">${I.shield} Security Score: 96%</span>
        </div>

        <div class="win-grid-home">
          <div style="display:flex;flex-direction:column;gap:16px;">
            <div class="kn-card">
              <div style="font-size:var(--text-sm);font-weight:600;margin-bottom:12px;">Quick Actions</div>
              <div style="display:flex;flex-wrap:wrap;gap:8px;">
                <button type="button" class="kn-btn kn-btn--primary" id="hGenBtn">${I.key} Generate Password</button>
                <button type="button" class="kn-btn kn-btn--secondary" id="hVaultBtn">${I.vault} Browse Vault</button>
                <button type="button" class="kn-btn kn-btn--secondary" id="hToolsBtn">${I.toolbox} Open Toolbox</button>
              </div>
            </div>

            <div class="kn-card">
              <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:12px;">
                <span style="font-size:var(--text-sm);font-weight:600;">Recently Accessed Vault Entries</span>
                <button type="button" class="kn-btn kn-btn--ghost" id="hAllVaultBtn" style="min-height:28px;padding:4px 8px;font-size:var(--text-xs);">View all</button>
              </div>
              <div style="display:flex;flex-direction:column;gap:8px;">
                ${D.vaultEntries.slice(0, 4).map(e => `
                  <div class="win-entry-row" data-home-entry="${e.id}">
                    <div style="width:36px;height:36px;border-radius:8px;background:var(--bg-surface-elevated);display:flex;align-items:center;justify-content:center;color:var(--accent-primary);font-weight:600;font-size:var(--text-xs);">${e.title.slice(0, 2).toUpperCase()}</div>
                    <div style="flex:1;min-width:0;">
                      <div style="font-size:var(--text-sm);font-weight:600;">${e.title}</div>
                      <div style="font-size:var(--text-xs);color:var(--text-secondary);">${e.username}</div>
                    </div>
                    <span class="kn-badge">${e.folder}</span>
                  </div>
                `).join('')}
              </div>
            </div>
          </div>

          <div style="display:flex;flex-direction:column;gap:16px;">
            <div class="kn-card" style="display:flex;flex-direction:column;gap:10px;">
              <div style="display:flex;align-items:center;justify-content:space-between;">
                <span style="font-size:var(--text-sm);font-weight:600;">Important Reminders</span>
                <span class="kn-badge kn-badge--warning">1 Attention</span>
              </div>
              <div style="font-size:var(--text-sm);color:var(--text-secondary);">
                <strong>Cloud Infrastructure</strong> (<code style="font-family:var(--font-mono);">ops@keynest.dev</code>) has no backup codes stored.
              </div>
              <button type="button" class="kn-btn kn-btn--secondary" id="hIdBtn" style="align-self:flex-start;">Review in Identity Center</button>
            </div>

            <div class="kn-card" style="display:flex;flex-direction:column;gap:8px;">
              <div style="font-size:var(--text-sm);font-weight:600;">Backup &amp; Device Status</div>
              <div style="display:flex;justify-content:space-between;font-size:var(--text-xs);color:var(--text-secondary);"><span>Last Local Snapshot</span><span style="color:var(--text-primary);">Today, 18:40</span></div>
              <div style="display:flex;justify-content:space-between;font-size:var(--text-xs);color:var(--text-secondary);"><span>Trusted Devices</span><span style="color:var(--status-success);">Windows Workstation, Pixel 9 Pro</span></div>
            </div>
          </div>
        </div>
      </div>
    `;

    document.getElementById('hGenBtn').addEventListener('click', openPasswordGenerator);
    document.getElementById('hVaultBtn').addEventListener('click', () => { state.section = 'vault'; render(); });
    document.getElementById('hAllVaultBtn').addEventListener('click', () => { state.section = 'vault'; render(); });
    document.getElementById('hToolsBtn').addEventListener('click', () => { state.section = 'toolbox'; render(); });
    document.getElementById('hIdBtn').addEventListener('click', () => { state.section = 'identity'; render(); });
    contentEl.querySelectorAll('[data-home-entry]').forEach(row => {
      row.addEventListener('click', () => {
        state.section = 'vault';
        state.selectedEntryId = row.dataset.homeEntry;
        render();
      });
    });
  }

  function renderVault() {
    const q = state.vaultQuery.trim().toLowerCase();
    const list = D.vaultEntries.filter(e => {
      const matchF = state.vaultFilter === 'all' ? true : state.vaultFilter === 'fav' ? e.favourite : e.type === state.vaultFilter;
      const matchQ = !q || e.title.toLowerCase().includes(q) || e.username.toLowerCase().includes(q) || e.folder.toLowerCase().includes(q);
      return matchF && matchQ;
    });

    const selected = D.vaultEntries.find(e => e.id === state.selectedEntryId) || list[0];

    contentEl.innerHTML = `
      <div class="win-view-in win-split">
        <div class="win-list-pane">
          <div style="display:flex;flex-wrap:wrap;gap:6px;">
            ${['all', 'fav', 'password', 'note', 'recovery', 'identity'].map(f => `
              <button type="button" class="kn-chip ${state.vaultFilter === f ? 'is-active' : ''}" data-vf="${f}">${f === 'fav' ? 'Favourites' : f.charAt(0).toUpperCase() + f.slice(1)}</button>
            `).join('')}
          </div>
          <div style="display:flex;flex-direction:column;gap:6px;">
            ${list.map(e => `
              <div class="win-entry-row ${selected && selected.id === e.id ? 'is-selected' : ''}" data-vid="${e.id}">
                <div style="width:36px;height:36px;border-radius:8px;background:var(--bg-surface-elevated);display:flex;align-items:center;justify-content:center;color:var(--accent-primary);font-weight:600;font-size:var(--text-xs);flex-shrink:0;">${e.title.slice(0, 2).toUpperCase()}</div>
                <div style="flex:1;min-width:0;">
                  <div style="font-size:var(--text-sm);font-weight:600;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${e.title}</div>
                  <div style="font-size:var(--text-xs);color:var(--text-secondary);overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">${e.username}</div>
                </div>
              </div>
            `).join('')}
          </div>
        </div>

        <div class="win-detail-pane">
          ${selected ? `
            <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;padding-bottom:14px;border-bottom:1px solid var(--border-subtle);">
              <div>
                <h2 style="margin:0;font-size:var(--text-xl);font-weight:600;">${selected.title}</h2>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);margin-top:2px;">Folder: ${selected.folder} • Updated ${selected.updated}</div>
              </div>
              <span class="kn-badge kn-badge--ice">${selected.type}</span>
            </div>

            <div>
              <div style="font-size:var(--text-xs);color:var(--text-muted);margin-bottom:6px;">Username / Identifier</div>
              <div class="kn-secret-box">
                <span class="kn-secret-box__value">${selected.username}</span>
                <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" data-copy="${selected.username}" aria-label="Copy username">${I.copy}</button>
              </div>
            </div>

            <div>
              <div style="font-size:var(--text-xs);color:var(--text-muted);margin-bottom:6px;">Secret (Masked by default)</div>
              <div class="kn-secret-box">
                <span class="kn-secret-box__value ${state.revealed ? '' : 'is-masked'}" id="winSecretVal">${state.revealed ? selected.secret : '••••••••••••••••••••'}</span>
                <div class="kn-secret-box__actions">
                  <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="winRevealBtn" aria-label="Toggle secret visibility">${state.revealed ? I.eyeOff : I.eye}</button>
                  <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" data-copy="${selected.secret}" aria-label="Copy secret">${I.copy}</button>
                </div>
              </div>
            </div>

            ${selected.totp ? `
              <div>
                <div style="font-size:var(--text-xs);color:var(--text-muted);margin-bottom:6px;">Two-Factor Code (TOTP)</div>
                <div class="kn-secret-box">
                  <span style="font-family:var(--font-mono);font-size:var(--text-lg);font-weight:600;color:var(--accent-primary);">${selected.totp}</span>
                  <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" data-copy="${selected.totp.replace(/\s/g, '')}" aria-label="Copy TOTP">${I.copy}</button>
                </div>
              </div>
            ` : ''}

            <div>
              <div style="font-size:var(--text-xs);color:var(--text-muted);margin-bottom:6px;">Notes</div>
              <div style="font-size:var(--text-sm);color:var(--text-secondary);line-height:1.55;">${selected.notes}</div>
            </div>
          ` : `<div style="color:var(--text-secondary);">Select an entry to inspect</div>`}
        </div>
      </div>
    `;

    contentEl.querySelectorAll('[data-vf]').forEach(btn => {
      btn.addEventListener('click', () => { state.vaultFilter = btn.dataset.vf; renderVault(); });
    });
    contentEl.querySelectorAll('[data-vid]').forEach(row => {
      row.addEventListener('click', () => { state.selectedEntryId = row.dataset.vid; state.revealed = false; renderVault(); });
    });
    document.getElementById('winRevealBtn')?.addEventListener('click', () => {
      state.revealed = !state.revealed;
      renderVault();
    });
    contentEl.querySelectorAll('[data-copy]').forEach(btn => {
      btn.addEventListener('click', () => {
        navigator.clipboard?.writeText(btn.dataset.copy).catch(() => {});
        toast('Copied to clipboard');
      });
    });
  }

  function renderIdentity() {
    contentEl.innerHTML = `
      <div class="win-view-in">
        <h1 style="margin:0 0 16px;font-size:var(--text-xl);font-weight:600;">Identity Center</h1>
        <div style="display:grid;grid-template-columns:repeat(auto-fit, minmax(300px, 1fr));gap:16px;">
          ${D.identities.map(id => `
            <div class="kn-card" style="display:flex;flex-direction:column;gap:12px;">
              <div style="display:flex;align-items:center;justify-content:space-between;">
                <div>
                  <div style="font-size:var(--text-base);font-weight:600;">${id.name}</div>
                  <div style="font-size:var(--text-xs);color:var(--text-secondary);">${id.email}</div>
                </div>
                <span class="kn-badge ${id.status === 'secure' ? 'kn-badge--success' : 'kn-badge--warning'}">${id.statusLabel}</span>
              </div>
              <div style="display:flex;flex-direction:column;gap:6px;font-size:var(--text-xs);padding-top:10px;border-top:1px solid var(--border-subtle);">
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-muted);">Phone</span><span>${id.phone}</span></div>
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-muted);">2FA Method</span><span>${id.twoFactor}</span></div>
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-muted);">Recovery</span><span>${id.recoveryMethod}</span></div>
                <div style="display:flex;justify-content:space-between;"><span style="color:var(--text-muted);">Subscription</span><span>${id.subscription}</span></div>
              </div>
              <div style="display:flex;flex-wrap:wrap;gap:6px;">
                ${id.linkedEntries.map(le => `<span class="kn-badge kn-badge--ice">${le}</span>`).join('')}
              </div>
            </div>
          `).join('')}
        </div>
      </div>
    `;
  }

  function renderToolbox() {
    const tools = D.toolboxCategories
      .filter(c => state.toolCategory === 'all' || c.id === state.toolCategory)
      .flatMap(c => c.tools);
    const activeTool = D.toolboxCategories.flatMap(c => c.tools).find(t => t.id === state.selectedToolId) || tools[0];

    contentEl.innerHTML = `
      <div class="win-view-in win-split">
        <div class="win-list-pane">
          <div style="display:flex;flex-wrap:wrap;gap:6px;">
            <button type="button" class="kn-chip ${state.toolCategory === 'all' ? 'is-active' : ''}" data-tc="all">All</button>
            ${D.toolboxCategories.map(c => `<button type="button" class="kn-chip ${state.toolCategory === c.id ? 'is-active' : ''}" data-tc="${c.id}">${c.name}</button>`).join('')}
          </div>
          ${tools.map(t => `
            <div class="win-entry-row ${activeTool.id === t.id ? 'is-selected' : ''}" data-tid="${t.id}">
              <div>
                <div style="font-size:var(--text-sm);font-weight:600;">${t.name}</div>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);">${t.desc}</div>
              </div>
            </div>
          `).join('')}
        </div>

        <div class="win-detail-pane">
          <div>
            <h2 style="margin:0;font-size:var(--text-xl);font-weight:600;">${activeTool.name}</h2>
            <p style="margin:4px 0 0;font-size:var(--text-sm);color:var(--text-secondary);">${activeTool.desc}</p>
          </div>
          <textarea class="kn-input" id="winToolInput" rows="4" placeholder="Enter input payload…">Keynest-Desktop-Workspace-2026</textarea>
          <div style="display:flex;gap:8px;">
            <button type="button" class="kn-btn kn-btn--primary" id="winRunToolBtn">Execute Locally</button>
          </div>
          <div class="kn-secret-box">
            <span class="kn-secret-box__value" id="winToolOutput" style="white-space:normal;overflow-wrap:anywhere;">Ready — executes 100% offline</span>
            <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="winCopyToolBtn" aria-label="Copy output">${I.copy}</button>
          </div>
        </div>
      </div>
    `;

    contentEl.querySelectorAll('[data-tc]').forEach(btn => {
      btn.addEventListener('click', () => { state.toolCategory = btn.dataset.tc; renderToolbox(); });
    });
    contentEl.querySelectorAll('[data-tid]').forEach(row => {
      row.addEventListener('click', () => { state.selectedToolId = row.dataset.tid; renderToolbox(); });
    });
    document.getElementById('winRunToolBtn').addEventListener('click', async () => {
      const val = document.getElementById('winToolInput').value;
      const out = document.getElementById('winToolOutput');
      if (activeTool.id === 'pw-analyzer') {
        const res = D.estimateEntropy(val);
        out.textContent = `${res.label} — ${res.bits} bits of entropy`;
      } else if (activeTool.id === 'base64') {
        out.textContent = btoa(unescape(encodeURIComponent(val)));
      } else if (activeTool.id === 'uuid-gen') {
        out.textContent = crypto.randomUUID();
      } else if (activeTool.id === 'hash-gen') {
        const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(val));
        out.textContent = Array.from(new Uint8Array(buf)).map(b => b.toString(16).padStart(2, '0')).join('');
      } else {
        out.textContent = val.split('?')[0];
      }
      toast('Executed locally');
    });
    document.getElementById('winCopyToolBtn').addEventListener('click', () => {
      navigator.clipboard?.writeText(document.getElementById('winToolOutput').textContent).catch(() => {});
      toast('Output copied');
    });
  }

  function renderSettings() {
    contentEl.innerHTML = `
      <div class="win-view-in" style="max-width:860px;display:flex;flex-direction:column;gap:16px;">
        <h1 style="margin:0;font-size:var(--text-xl);font-weight:600;">Settings &amp; Security</h1>
        <div style="display:grid;grid-template-columns:repeat(auto-fit, minmax(320px, 1fr));gap:16px;">
          <div class="kn-card" style="display:flex;flex-direction:column;gap:14px;">
            <div style="font-size:var(--text-sm);font-weight:600;">Authentication &amp; Privacy</div>
            <div style="display:flex;align-items:center;justify-content:space-between;">
              <div>
                <div style="font-size:var(--text-sm);">Windows Hello Unlock</div>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);">Biometric / PIN quick unlock</div>
              </div>
              <button type="button" class="kn-switch" role="switch" aria-checked="${state.biometric}" id="winSwBio"><span class="kn-switch__thumb"></span></button>
            </div>
            <div style="display:flex;align-items:center;justify-content:space-between;">
              <div>
                <div style="font-size:var(--text-sm);">Privacy Window Masking</div>
                <div style="font-size:var(--text-xs);color:var(--text-secondary);">Hide secrets in Alt+Tab previews</div>
              </div>
              <button type="button" class="kn-switch" role="switch" aria-checked="${state.privacyBlur}" id="winSwPriv"><span class="kn-switch__thumb"></span></button>
            </div>
          </div>

          <div class="kn-card" style="display:flex;flex-direction:column;gap:12px;">
            <div style="font-size:var(--text-sm);font-weight:600;">Vault &amp; System</div>
            <div style="display:flex;justify-content:space-between;font-size:var(--text-sm);"><span>Auto-lock Timeout</span><span class="kn-badge kn-badge--ice">5 minutes</span></div>
            <div style="display:flex;justify-content:space-between;font-size:var(--text-sm);"><span>Backup &amp; Restore</span><span style="color:var(--text-secondary);">Encrypted Local</span></div>
            <div style="display:flex;justify-content:space-between;font-size:var(--text-sm);"><span>Updates</span><span style="color:var(--status-success);">Up to date (1.0.0)</span></div>
            <button type="button" class="kn-btn kn-btn--danger" id="winLockConfirmBtn" style="margin-top:4px;">Lock Vault Now</button>
          </div>
        </div>
      </div>
    `;

    document.getElementById('winSwBio').addEventListener('click', (e) => {
      state.biometric = !state.biometric;
      e.currentTarget.setAttribute('aria-checked', String(state.biometric));
      toast(state.biometric ? 'Windows Hello enabled' : 'Windows Hello disabled');
    });
    document.getElementById('winSwPriv').addEventListener('click', (e) => {
      state.privacyBlur = !state.privacyBlur;
      e.currentTarget.setAttribute('aria-checked', String(state.privacyBlur));
      toast('Window masking updated');
    });
    document.getElementById('winLockConfirmBtn').addEventListener('click', () => {
      document.getElementById('winDialogTitle').textContent = 'Lock Keynest Vault?';
      document.getElementById('winDialogBody').innerHTML = `<p class="kn-dialog__desc">All unmasked secrets will be cleared from memory immediately.</p>`;
      document.getElementById('winDialogActions').innerHTML = `
        <button type="submit" value="cancel" class="kn-btn kn-btn--secondary" autofocus>Cancel</button>
        <button type="submit" value="lock" class="kn-btn kn-btn--danger">Lock Vault</button>
      `;
      dialog.showModal();
    });
  }

  function openPasswordGenerator() {
    let pw = D.generatePassword(20, true, true, true);
    document.getElementById('winDialogTitle').textContent = 'Password Generator';
    document.getElementById('winDialogBody').innerHTML = `
      <div class="kn-secret-box" style="margin-bottom:10px;">
        <span class="kn-secret-box__value" id="winGenVal">${pw}</span>
        <button type="button" class="kn-btn kn-btn--ghost kn-btn--icon" id="winRegenBtn" aria-label="Regenerate">${I.refresh}</button>
      </div>
      <div style="font-size:var(--text-xs);color:var(--text-secondary);">20 characters • Cryptographically random</div>
    `;
    document.getElementById('winDialogActions').innerHTML = `
      <button type="submit" value="cancel" class="kn-btn kn-btn--secondary">Close</button>
      <button type="submit" value="copy" class="kn-btn kn-btn--primary" autofocus>Copy Password</button>
    `;
    document.getElementById('winRegenBtn').addEventListener('click', () => {
      pw = D.generatePassword(20, true, true, true);
      document.getElementById('winGenVal').textContent = pw;
    });
    dialog.showModal();
  }

  dialog.addEventListener('close', () => {
    if (dialog.returnValue === 'copy') {
      navigator.clipboard?.writeText(document.getElementById('winGenVal')?.textContent || '').catch(() => {});
      toast('Password copied to clipboard');
    } else if (dialog.returnValue === 'lock') {
      toast('Vault locked');
    }
    dialog.returnValue = '';
  });

  function render() {
    renderNav();
    if (state.section === 'home') renderHome();
    else if (state.section === 'vault') renderVault();
    else if (state.section === 'identity') renderIdentity();
    else if (state.section === 'toolbox') renderToolbox();
    else renderSettings();
  }

  render();
  playIntro();
})();

// Keynest Shared Prototype Data & Utility Functions
window.KeynestData = {
  vaultEntries: [
    {
      id: 'v1',
      title: 'GitHub',
      type: 'password',
      folder: 'Development',
      favourite: true,
      username: 'alex.mercer@keynest.dev',
      secret: 'kN9#vQ2!mX8pL4@zW7',
      url: 'https://github.com',
      totp: '482 910',
      updated: '2 hours ago',
      tags: ['2FA', 'SSH'],
      notes: 'Hardware passkey + TOTP enabled. Recovery codes stored in Vault.'
    },
    {
      id: 'v2',
      title: 'Proton Mail',
      type: 'password',
      folder: 'Personal',
      favourite: true,
      username: 'alex.mercer@proton.me',
      secret: 'Tr9$bN4&yP6cK1!qR8',
      url: 'https://account.proton.me',
      totp: '193 744',
      updated: 'Yesterday',
      tags: ['Primary Email', '2FA'],
      notes: 'Primary recovery email for banking and cloud accounts.'
    },
    {
      id: 'v3',
      title: 'Cloudflare',
      type: 'password',
      folder: 'Infrastructure',
      favourite: false,
      username: 'ops@keynest.dev',
      secret: 'Cf7*wM2@jV9nB5#xL3',
      url: 'https://dash.cloudflare.com',
      totp: '805 231',
      updated: '4 days ago',
      tags: ['DNS', '2FA'],
      notes: 'Production DNS and Workers registrar.'
    },
    {
      id: 'v4',
      title: 'Home Lab NAS Key',
      type: 'note',
      folder: 'Infrastructure',
      favourite: false,
      username: 'root / luks-pool-01',
      secret: 'vault-nas-8841-alpha-charlie-9021-zulu',
      url: '192.168.1.40',
      totp: null,
      updated: '1 week ago',
      tags: ['Encryption', 'Local'],
      notes: 'LUKS volume passphrase for cold backup array. Never store in cloud.'
    },
    {
      id: 'v5',
      title: 'GitHub Recovery Codes',
      type: 'recovery',
      folder: 'Development',
      favourite: false,
      username: '10 single-use codes',
      secret: '84920-11294  39401-88210  77102-44912',
      url: 'https://github.com/settings/security',
      totp: null,
      updated: '2 weeks ago',
      tags: ['Backup Codes'],
      notes: 'Generated Dec 2026. 8 codes remaining.'
    },
    {
      id: 'v6',
      title: 'Alex Mercer — Passport & Tax ID',
      type: 'identity',
      folder: 'Personal',
      favourite: true,
      username: 'ID: KN-9940-281A',
      secret: 'P88492019-US  •  TIN: 99-0482910',
      url: 'Local Encrypted Record',
      totp: null,
      updated: '1 month ago',
      tags: ['Government', 'Identity'],
      notes: 'Expires 2031-08-14. Verified scan attached in local vault.'
    }
  ],

  identities: [
    {
      id: 'id1',
      name: 'Personal Identity',
      email: 'alex.mercer@proton.me',
      phone: '+1 (415) 555-0194',
      twoFactor: 'Passkey + TOTP',
      recoveryMethod: 'YubiKey 5C + Recovery Kit',
      backupCodesCount: 8,
      subscription: 'Proton Unlimited ($9.99/mo)',
      linkedEntries: ['Proton Mail', 'Alex Mercer — Passport & Tax ID'],
      status: 'secure',
      statusLabel: 'Protected'
    },
    {
      id: 'id2',
      name: 'Developer & OSS',
      email: 'alex.mercer@keynest.dev',
      phone: '+1 (415) 555-0194',
      twoFactor: 'Hardware Key + TOTP',
      recoveryMethod: '10 Backup Codes',
      backupCodesCount: 8,
      subscription: 'GitHub Pro ($4/mo)',
      linkedEntries: ['GitHub', 'Cloudflare'],
      status: 'secure',
      statusLabel: 'Protected'
    },
    {
      id: 'id3',
      name: 'Cloud Infrastructure',
      email: 'ops@keynest.dev',
      phone: 'Not configured',
      twoFactor: 'TOTP Only',
      recoveryMethod: 'Secondary Admin Email',
      backupCodesCount: 0,
      subscription: 'Cloudflare Pro ($20/mo)',
      linkedEntries: ['Cloudflare', 'Home Lab NAS Key'],
      status: 'attention',
      statusLabel: 'Add Backup Codes'
    }
  ],

  toolboxCategories: [
    {
      id: 'security',
      name: 'Security & Crypto',
      tools: [
        { id: 'pw-analyzer', name: 'Password Entropy Analyzer', desc: 'Check strength, entropy bits, and crack-time estimate locally.', fav: true },
        { id: 'hash-gen', name: 'SHA-256 Hash Generator', desc: 'Compute cryptographic digests in-memory without network calls.', fav: true },
        { id: 'uuid-gen', name: 'UUID v4 Generator', desc: 'Generate cryptographically random v4 identifiers.', fav: false }
      ]
    },
    {
      id: 'encoding',
      name: 'Developer & Encoding',
      tools: [
        { id: 'base64', name: 'Base64 Encoder / Decoder', desc: 'Convert UTF-8 strings to and from Base64 safely.', fav: true },
        { id: 'json-fmt', name: 'JSON Formatter', desc: 'Validate and pretty-print JSON payloads.', fav: false }
      ]
    },
    {
      id: 'network',
      name: 'Network & Web',
      tools: [
        { id: 'url-clean', name: 'URL Tracking Stripper', desc: 'Remove utm_* and tracking parameters from shared links.', fav: false },
        { id: 'jwt-peek', name: 'JWT Header Inspector', desc: 'Inspect token claims locally without sending tokens online.', fav: false }
      ]
    }
  ],

  generatePassword(length = 18, upper = true, numbers = true, symbols = true) {
    let chars = 'abcdefghijkmnopqrstuvwxyz';
    if (upper) chars += 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    if (numbers) chars += '23456789';
    if (symbols) chars += '!@#$%^&*-_=+?';
    const arr = new Uint32Array(length);
    crypto.getRandomValues(arr);
    let out = '';
    for (let i = 0; i < length; i++) {
      out += chars[arr[i] % chars.length];
    }
    return out;
  },

  estimateEntropy(pw) {
    if (!pw) return { bits: 0, label: 'Empty', tone: 'warning' };
    let pool = 0;
    if (/[a-z]/.test(pw)) pool += 26;
    if (/[A-Z]/.test(pw)) pool += 26;
    if (/[0-9]/.test(pw)) pool += 10;
    if (/[^a-zA-Z0-9]/.test(pw)) pool += 32;
    const bits = Math.round(pw.length * Math.log2(pool || 1));
    if (bits >= 80) return { bits, label: 'Very Strong', tone: 'success' };
    if (bits >= 55) return { bits, label: 'Strong', tone: 'ice' };
    if (bits >= 35) return { bits, label: 'Moderate', tone: 'warning' };
    return { bits, label: 'Weak', tone: 'danger' };
  }
};

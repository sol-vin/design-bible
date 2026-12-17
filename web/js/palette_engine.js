/**
 * SolvinPaletteEngine — Canonical 102-Palette Switcher, Searchable Catalog Modal & Token Synchronizer
 * Works across both local file:// documents and HTTP/HTTPS sol.vin applications.
 */
(function(window) {
  'use strict';

  function iconHtml(name) {
    var map = window.SOLVIN_ICONS || {};
    var svg = map[name] || '';
    return '<span class="fa-icon" data-icon="' + name + '">' + svg + '</span>';
  }

  var PaletteEngine = {
    palettes: [],
    currentIndex: 0,
    currentPalette: null,
    STORAGE_KEY: 'solvin_palette_id',

    init: function(palettesList) {
      this.palettes = palettesList || window.SITE_PALETTES || window.SOLVIN_PALETTES || [];
      if (!this.palettes.length) return;

      var saved = this.loadSavedId();
      var idx = 0;
      if (saved) {
        for (var i = 0; i < this.palettes.length; i++) {
          if (this.palettes[i].id === saved) { idx = i; break; }
        }
      }
      this.ensureModal();
      this.bindSwapButton();
      this.selectByIndex(idx, false);
    },

    loadSavedId: function() {
      try {
        var ls = window.localStorage && window.localStorage.getItem(this.STORAGE_KEY);
        if (ls) return ls;
      } catch (e) {}
      var m = document.cookie.match(/(?:^|; )solvin_palette_id=([^;]*)/);
      return m ? decodeURIComponent(m[1]) : null;
    },

    saveId: function(id) {
      try {
        if (window.localStorage) window.localStorage.setItem(this.STORAGE_KEY, id);
      } catch (e) {}
      try {
        document.cookie = 'solvin_palette_id=' + encodeURIComponent(id) + '; max-age=31536000; path=/; SameSite=Lax';
      } catch (e) {}
    },

    selectByIndex: function(index, persist) {
      if (!this.palettes.length) return;
      var len = this.palettes.length;
      this.currentIndex = ((index % len) + len) % len;
      this.currentPalette = this.palettes[this.currentIndex];
      this.applyPalette(this.currentPalette);
      if (persist !== false) this.saveId(this.currentPalette.id);
    },

    selectById: function(id) {
      for (var i = 0; i < this.palettes.length; i++) {
        if (this.palettes[i].id === id) {
          this.selectByIndex(i, true);
          return;
        }
      }
    },

    nextPalette: function() {
      this.selectByIndex(this.currentIndex + 1, true);
    },

    prevPalette: function() {
      this.selectByIndex(this.currentIndex - 1, true);
    },

    randomPalette: function() {
      if (this.palettes.length < 2) return;
      var next = this.currentIndex;
      while (next === this.currentIndex) {
        next = Math.floor(Math.random() * this.palettes.length);
      }
      this.selectByIndex(next, true);
      this.renderCatalogGrid(this.currentSearchQuery || '');
    },

    resetDefault: function() {
      this.selectById('warm_paper');
    },

    applyPalette: function(pal) {
      if (!pal) return;
      var root = document.documentElement;
      root.setAttribute('data-palette', pal.id);
      var vars = pal.variables || {};
      for (var key in vars) {
        if (Object.prototype.hasOwnProperty.call(vars, key)) {
          root.style.setProperty('--' + key.replace(/_/g, '-'), vars[key]);
        }
      }
      var nameEl = document.getElementById('palette-name-label');
      if (nameEl) nameEl.textContent = pal.name;
      var dotEl = document.getElementById('palette-swatch-dot');
      if (dotEl) dotEl.style.backgroundColor = pal.accent_color || pal.border_active;

      try {
        document.dispatchEvent(new CustomEvent('palettechange', { detail: { palette: pal } }));
      } catch (e) {}
    },

    bindSwapButton: function() {
      var self = this;
      var btn = document.getElementById('palette-swap-btn');
      if (btn && !btn.dataset.bound) {
        btn.dataset.bound = 'true';
        btn.addEventListener('click', function(e) {
          if (e.shiftKey) {
            self.openModal();
          } else {
            self.nextPalette();
          }
        });
        btn.addEventListener('contextmenu', function(e) {
          e.preventDefault();
          self.prevPalette();
        });
      }
      var catBtn = document.getElementById('palette-catalog-btn');
      if (catBtn && !catBtn.dataset.bound) {
        catBtn.dataset.bound = 'true';
        catBtn.addEventListener('click', function() { self.openModal(); });
      }
    },

    ensureModal: function() {
      if (document.getElementById('palette-picker-modal-overlay')) return;
      var self = this;
      var overlay = document.createElement('div');
      overlay.id = 'palette-picker-modal-overlay';
      overlay.className = 'solvin-modal-overlay';
      overlay.innerHTML =
        '<div class="solvin-window palette-picker-window" data-modal-window="true">' +
          '<div class="window-header">' +
            '<div class="window-title"><span class="window-header-icon">' + iconHtml('palette') + '</span><span>THEME // PALETTE CATALOG (102 PALETTES)</span></div>' +
            '<div class="window-controls">' +
              '<button type="button" class="window-btn" id="palette-modal-close" title="Close">' +
                '<span class="window-btn-bracket">' + iconHtml('bracket-square') + '</span>' +
                '<span class="window-btn-icon-wrap">' + iconHtml('xmark') + '</span>' +
                '<span class="window-btn-bracket">' + iconHtml('bracket-square-right') + '</span>' +
              '</button>' +
            '</div>' +
          '</div>' +
          '<div class="window-body palette-modal-body">' +
            '<div class="palette-modal-top-bar">' +
              '<div class="solvin-input-wrap" style="flex:1;min-width:220px;">' +
                '<span class="solvin-input-icon">' + iconHtml('magnifying-glass') + '</span>' +
                '<input type="text" id="palette-search-input" class="solvin-input" placeholder="Search 102 palettes by name or id (e.g. Warm Paper, Vampire, GameStation, Monokai)..." />' +
              '</div>' +
              '<button type="button" id="palette-random-btn" class="solvin-btn">' + iconHtml('dice') + '<span>RANDOM PALETTE</span></button>' +
              '<button type="button" id="palette-reset-btn" class="solvin-btn">' + iconHtml('rotate-right') + '<span>WARM PAPER</span></button>' +
            '</div>' +
            '<div id="palette-picker-grid"></div>' +
          '</div>' +
        '</div>';
      document.body.appendChild(overlay);

      overlay.addEventListener('click', function(e) {
        if (e.target === overlay) self.closeModal();
      });
      document.getElementById('palette-modal-close').addEventListener('click', function() { self.closeModal(); });
      document.getElementById('palette-random-btn').addEventListener('click', function() { self.randomPalette(); });
      document.getElementById('palette-reset-btn').addEventListener('click', function() {
        self.resetDefault();
        self.renderCatalogGrid(self.currentSearchQuery || '');
      });
      document.getElementById('palette-search-input').addEventListener('input', function(e) {
        self.currentSearchQuery = e.target.value || '';
        self.renderCatalogGrid(self.currentSearchQuery);
      });
    },

    openModal: function() {
      this.ensureModal();
      this.currentSearchQuery = '';
      var inp = document.getElementById('palette-search-input');
      if (inp) inp.value = '';
      this.renderCatalogGrid('');
      document.getElementById('palette-picker-modal-overlay').classList.add('is-active');
      if (inp) inp.focus();
    },

    closeModal: function() {
      var el = document.getElementById('palette-picker-modal-overlay');
      if (el) el.classList.remove('is-active');
    },

    renderCatalogGrid: function(query) {
      var grid = document.getElementById('palette-picker-grid');
      if (!grid) return;
      var q = (query || '').trim().toLowerCase();
      var self = this;
      grid.innerHTML = '';

      this.palettes.forEach(function(p, idx) {
        if (q && p.name.toLowerCase().indexOf(q) === -1 && p.id.toLowerCase().indexOf(q) === -1) return;
        var card = document.createElement('button');
        card.type = 'button';
        card.className = 'palette-card-item' + (self.currentPalette && self.currentPalette.id === p.id ? ' is-selected' : '');
        card.style.backgroundColor = p.bg_window;
        card.style.color = p.text_color;
        card.style.borderColor = p.border_color;
        card.style.boxShadow = '2px 2px 0px ' + p.shadow_color;
        card.innerHTML =
          '<div style="display:flex;justify-content:space-between;align-items:center;width:100%;font-family:var(--font-mono);font-size:0.76rem;font-weight:700;">' +
            '<span style="overflow:hidden;text-overflow:ellipsis;white-space:nowrap;">' + p.name + '</span>' +
            '<span style="opacity:0.7;font-size:0.68rem;">' + (p.is_dark ? 'DARK' : 'LIGHT') + '</span>' +
          '</div>' +
          '<div class="palette-card-swatches" style="border-color:' + p.border_color + ';width:100%;">' +
            '<span style="background:' + p.bg_color + '"></span>' +
            '<span style="background:' + p.bg_window + '"></span>' +
            '<span style="background:' + p.border_color + '"></span>' +
            '<span style="background:' + p.accent_color + '"></span>' +
            '<span style="background:' + p.accent_secondary + '"></span>' +
          '</div>';
        card.addEventListener('click', function() {
          self.selectByIndex(idx, true);
          self.renderCatalogGrid(q);
        });
        grid.appendChild(card);
      });
    }
  };

  window.PaletteEngine = PaletteEngine;
})(window);

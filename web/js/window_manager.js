/**
 * SolvinWindowManager — Interactive Minimize (Vertical & Rail), Maximize/Restore,
 * Close-to-Restore-Chip, Snap-Back Header Dragging, and TextBox Input Controllers.
 */
(function(window) {
  'use strict';

  function iconHtml(name) {
    var map = window.SOLVIN_ICONS || {};
    return '<span class="fa-icon" data-icon="' + name + '">' + (map[name] || '') + '</span>';
  }

  function bracketBtnHtml(cls, title, iconName) {
    return '<button type="button" class="window-btn ' + cls + '" title="' + title + '">' +
      '<span class="window-btn-bracket">' + iconHtml('bracket-square') + '</span>' +
      '<span class="window-btn-icon-wrap">' + iconHtml(iconName) + '</span>' +
      '<span class="window-btn-bracket">' + iconHtml('bracket-square-right') + '</span>' +
    '</button>';
  }

  var SolvinWindowManager = {
    init: function(scope) {
      scope = scope || document;
      this.hydrateIcons(scope);
      this.initWindows(scope);
      this.initInputs(scope);
      this.initTabs(scope);
      this.initModals(scope);
    },

    hydrateIcons: function(scope) {
      var map = window.SOLVIN_ICONS || {};
      var placeholders = scope.querySelectorAll('[data-fa-icon]');
      for (var i = 0; i < placeholders.length; i++) {
        var el = placeholders[i];
        var key = el.getAttribute('data-fa-icon');
        if (key && map[key] && !el.dataset.hydrated) {
          el.dataset.hydrated = 'true';
          el.innerHTML = map[key];
        }
      }
    },

    initWindows: function(scope) {
      var self = this;
      var wins = scope.querySelectorAll('.solvin-window, .terminal-window');
      for (var i = 0; i < wins.length; i++) {
        var win = wins[i];
        if (win.dataset.winBound || win.dataset.modalWindow === 'true') continue;
        win.dataset.winBound = 'true';

        var hdr = win.querySelector(':scope > .window-header');
        if (!hdr) continue;

        var ctrls = hdr.querySelector('.window-controls');
        if (!ctrls && win.dataset.autoControls !== 'false') {
          ctrls = document.createElement('div');
          ctrls.className = 'window-controls';
          var html = '';
          if (win.dataset.minimizable !== 'false') html += bracketBtnHtml('window-btn-minimize', 'Minimize / Collapse', 'minus');
          if (win.dataset.maximizable !== 'false') html += bracketBtnHtml('window-btn-maximize', 'Maximize / Restore', 'window-maximize');
          if (win.dataset.closable !== 'false') html += bracketBtnHtml('window-btn-close', 'Close Window', 'xmark');
          ctrls.innerHTML = html;
          hdr.appendChild(ctrls);
        }

        this.bindWindowActions(win, hdr);
        if (win.dataset.windowDrag !== 'false') {
          this.bindSnapBackDrag(win, hdr);
        }
      }

      // Reset workspace buttons if present
      var resetBtns = scope.querySelectorAll('[data-workspace-reset]');
      for (var j = 0; j < resetBtns.length; j++) {
        resetBtns[j].addEventListener('click', function() {
          var wsId = this.getAttribute('data-workspace-reset');
          var ws = document.getElementById(wsId);
          if (ws) self.resetWorkspace(ws);
        });
      }
    },

    bindWindowActions: function(win, hdr) {
      var self = this;
      var minBtn = hdr.querySelector('.window-btn-minimize');
      var maxBtn = hdr.querySelector('.window-btn-maximize');
      var clsBtn = hdr.querySelector('.window-btn-close');

      if (minBtn) {
        minBtn.addEventListener('click', function(e) {
          e.stopPropagation();
          self.toggleMinimize(win);
        });
      }
      if (maxBtn) {
        maxBtn.addEventListener('click', function(e) {
          e.stopPropagation();
          self.toggleMaximize(win);
        });
      }
      if (clsBtn) {
        clsBtn.addEventListener('click', function(e) {
          e.stopPropagation();
          self.closeWindow(win);
        });
      }
      hdr.addEventListener('dblclick', function(e) {
        if (e.target.closest('.window-controls, button, a, input')) return;
        if (win.classList.contains('is-rail-minimized') || win.classList.contains('is-minimized')) {
          self.toggleMinimize(win);
        } else if (win.dataset.maximizable !== 'false') {
          self.toggleMaximize(win);
        }
      });
    },

    toggleMinimize: function(win) {
      var isRail = win.getAttribute('data-collapse') === 'rail';
      var ws = win.closest('.solvin-workspace');
      if (win.classList.contains('is-maximized') || win.classList.contains('is-viewport-maximized')) {
        this.toggleMaximize(win);
      }

      if (isRail) {
        var nowRail = !win.classList.contains('is-rail-minimized');
        win.classList.toggle('is-rail-minimized', nowRail);
        this.setBtnIcon(win, '.window-btn-minimize', nowRail ? 'plus' : 'minus');
      } else {
        var nowMin = !win.classList.contains('is-minimized');
        win.classList.toggle('is-minimized', nowMin);
        this.setBtnIcon(win, '.window-btn-minimize', nowMin ? 'plus' : 'minus');
      }
      if (ws) this.syncWorkspaceState(ws);
    },

    toggleMaximize: function(win) {
      win.classList.remove('is-minimized', 'is-rail-minimized');
      this.setBtnIcon(win, '.window-btn-minimize', 'minus');

      var ws = win.closest('.solvin-workspace');
      if (ws) {
        var willMax = !win.classList.contains('is-maximized');
        var siblings = ws.querySelectorAll('.solvin-workspace-panes > .solvin-window');
        for (var i = 0; i < siblings.length; i++) {
          siblings[i].classList.remove('is-maximized');
          this.setBtnIcon(siblings[i], '.window-btn-maximize', 'window-maximize');
        }
        if (willMax) {
          win.classList.add('is-maximized');
          this.setBtnIcon(win, '.window-btn-maximize', 'window-restore');
        }
        this.syncWorkspaceState(ws);
      } else {
        var vMax = !win.classList.contains('is-viewport-maximized');
        win.classList.toggle('is-viewport-maximized', vMax);
        this.setBtnIcon(win, '.window-btn-maximize', vMax ? 'window-restore' : 'window-maximize');
      }
    },

    closeWindow: function(win) {
      var modalOverlay = win.closest('.solvin-modal-overlay, .skill-modal-overlay');
      if (modalOverlay) {
        modalOverlay.classList.remove('is-active');
        return;
      }
      win.classList.remove('is-maximized', 'is-viewport-maximized');
      win.classList.add('is-closed');
      var ws = win.closest('.solvin-workspace');
      if (ws) {
        this.syncWorkspaceState(ws);
      }
    },

    restoreWindow: function(win) {
      win.classList.remove('is-closed', 'is-minimized', 'is-rail-minimized');
      this.setBtnIcon(win, '.window-btn-minimize', 'minus');
      var ws = win.closest('.solvin-workspace');
      if (ws) this.syncWorkspaceState(ws);
    },

    resetWorkspace: function(ws) {
      var panes = ws.querySelectorAll('.solvin-workspace-panes > .solvin-window');
      for (var i = 0; i < panes.length; i++) {
        panes[i].classList.remove('is-closed', 'is-minimized', 'is-rail-minimized', 'is-maximized');
        this.setBtnIcon(panes[i], '.window-btn-minimize', 'minus');
        this.setBtnIcon(panes[i], '.window-btn-maximize', 'window-maximize');
      }
      this.syncWorkspaceState(ws);
    },

    syncWorkspaceState: function(ws) {
      var self = this;
      var panes = ws.querySelectorAll('.solvin-workspace-panes > .solvin-window');
      var anyMax = false;
      var closedPanes = [];
      for (var i = 0; i < panes.length; i++) {
        if (panes[i].classList.contains('is-maximized') && !panes[i].classList.contains('is-closed')) anyMax = true;
        if (panes[i].classList.contains('is-closed')) closedPanes.push(panes[i]);
      }
      ws.classList.toggle('has-maximized', anyMax);

      var strip = ws.querySelector(':scope > .solvin-restore-strip');
      if (!strip) {
        strip = document.createElement('div');
        strip.className = 'solvin-restore-strip';
        ws.insertBefore(strip, ws.firstChild);
      }
      strip.innerHTML = '';
      if (closedPanes.length > 0) {
        strip.classList.add('has-items');
        var lbl = document.createElement('span');
        lbl.className = 'solvin-restore-label';
        lbl.textContent = 'CLOSED PANES // CLICK TO RESTORE:';
        strip.appendChild(lbl);

        closedPanes.forEach(function(cp) {
          var titleText = cp.getAttribute('data-window-title') ||
            (cp.querySelector('.window-title') ? cp.querySelector('.window-title').textContent.trim() : 'Window');
          var iconKey = cp.getAttribute('data-window-icon') || 'window';
          var chip = document.createElement('button');
          chip.type = 'button';
          chip.className = 'solvin-btn solvin-btn-sm';
          chip.innerHTML = iconHtml('plus') + iconHtml(iconKey) + '<span>' + titleText + '</span>';
          chip.addEventListener('click', function() { self.restoreWindow(cp); });
          strip.appendChild(chip);
        });
      } else {
        strip.classList.remove('has-items');
      }
    },

    setBtnIcon: function(win, selector, iconName) {
      var wrap = win.querySelector(':scope > .window-header ' + selector + ' .window-btn-icon-wrap');
      if (wrap) wrap.innerHTML = iconHtml(iconName);
    },

    bindSnapBackDrag: function(win, hdr) {
      var startX = 0, startY = 0, dragging = false, moved = false;
      hdr.style.cursor = 'grab';

      function onMove(e) {
        if (!dragging) return;
        var dx = e.clientX - startX;
        var dy = e.clientY - startY;
        if (Math.abs(dx) > 2 || Math.abs(dy) > 2) moved = true;
        win.style.transform = 'translate(' + dx + 'px, ' + dy + 'px)';
      }

      function onUp() {
        if (!dragging) return;
        dragging = false;
        document.removeEventListener('mousemove', onMove);
        document.removeEventListener('mouseup', onUp);
        hdr.style.cursor = 'grab';
        if (moved) {
          win.style.transition = 'transform 0.32s cubic-bezier(0.25, 0.8, 0.25, 1)';
          win.style.transform = 'translate(0px, 0px)';
          setTimeout(function() {
            win.style.transition = '';
            win.style.transform = '';
            win.style.zIndex = '';
          }, 340);
        } else {
          win.style.zIndex = '';
        }
      }

      hdr.addEventListener('mousedown', function(e) {
        if (e.button !== 0) return;
        if (e.target.closest('.window-controls, button, a, input, select, textarea')) return;
        if (win.classList.contains('is-viewport-maximized')) return;
        dragging = true;
        moved = false;
        startX = e.clientX;
        startY = e.clientY;
        win.style.transition = 'none';
        win.style.zIndex = '900';
        hdr.style.cursor = 'grabbing';
        document.addEventListener('mousemove', onMove);
        document.addEventListener('mouseup', onUp);
      });
    },

    initInputs: function(scope) {
      // Clear buttons on .solvin-input-wrap
      var clears = scope.querySelectorAll('.solvin-input-clear');
      for (var i = 0; i < clears.length; i++) {
        clears[i].addEventListener('click', function() {
          var wrap = this.closest('.solvin-input-wrap');
          var inp = wrap ? wrap.querySelector('input') : null;
          if (inp) {
            inp.value = '';
            inp.dispatchEvent(new Event('input', { bubbles: true }));
            inp.focus();
          }
        });
      }

      // Multi-line .solvin-textarea-box counters, wrap toggles & copy buttons
      var boxes = scope.querySelectorAll('.solvin-textarea-box');
      for (var j = 0; j < boxes.length; j++) {
        (function(box) {
          var ta = box.querySelector('.solvin-textarea');
          var meta = box.querySelector('.solvin-textarea-meta');
          var wrapCb = box.querySelector('[data-textarea-wrap]');
          var copyBtn = box.querySelector('[data-textarea-copy]');

          function refreshStats() {
            if (!ta || !meta) return;
            var txt = ta.value || '';
            var lines = txt ? txt.split(/\r?\n/).length : 0;
            var words = txt.trim() ? txt.trim().split(/\s+/).length : 0;
            meta.textContent = lines + ' lines | ' + words + ' words';
          }
          if (ta) {
            ta.addEventListener('input', refreshStats);
            refreshStats();
          }
          if (wrapCb && ta) {
            wrapCb.addEventListener('change', function() {
              ta.classList.toggle('is-nowrap', !this.checked);
            });
          }
          if (copyBtn && ta) {
            copyBtn.addEventListener('click', function() {
              if (navigator.clipboard) navigator.clipboard.writeText(ta.value || '');
              var span = copyBtn.querySelector('span:last-child');
              if (span) {
                var orig = span.textContent;
                span.textContent = 'COPIED';
                setTimeout(function() { span.textContent = orig; }, 1200);
              }
            });
          }
        })(boxes[j]);
      }
    },

    initTabs: function(scope) {
      var tabGroups = scope.querySelectorAll('[data-tab-group]');
      for (var i = 0; i < tabGroups.length; i++) {
        (function(group) {
          var groupName = group.getAttribute('data-tab-group');
          var btns = group.querySelectorAll('[data-tab-target]');
          btns.forEach(function(btn) {
            btn.addEventListener('click', function() {
              var targetId = btn.getAttribute('data-tab-target');
              btns.forEach(function(b) { b.classList.toggle('active', b === btn); });
              var panels = document.querySelectorAll('[data-tab-panel="' + groupName + '"]');
              panels.forEach(function(p) {
                p.style.display = (p.id === targetId) ? 'block' : 'none';
              });
            });
          });
        })(tabGroups[i]);
      }
    },

    initModals: function(scope) {
      var openers = scope.querySelectorAll('[data-open-modal]');
      for (var i = 0; i < openers.length; i++) {
        openers[i].addEventListener('click', function() {
          var id = this.getAttribute('data-open-modal');
          var el = document.getElementById(id);
          if (el) el.classList.add('is-active');
        });
      }
      var overlays = scope.querySelectorAll('.solvin-modal-overlay');
      for (var j = 0; j < overlays.length; j++) {
        overlays[j].addEventListener('click', function(e) {
          if (e.target === this) this.classList.remove('is-active');
        });
      }
    }
  };

  window.SolvinWindowManager = SolvinWindowManager;
})(window);

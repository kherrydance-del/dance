(function initOkazakiDanceMenu() {
      try {
        const menuEl = document.getElementById('danceMenu');
        const tabsEl = document.getElementById('danceTabs');
        const rowsEl = document.getElementById('danceRows');
        const progressEl = document.getElementById('tabProgress');
        const f9BadgeBtn = document.getElementById('f9BadgeBtn');
        const f9CloseBtn = document.getElementById('f9CloseBtn');
        const isFiveMNui = typeof GetParentResourceName === 'function';
        let previewNoticeTimer = null;

        function showPreviewNotice() {
          if (isFiveMNui) return;
          let notice = document.getElementById('previewNotice');
          if (!notice) {
            notice = document.createElement('div');
            notice.id = 'previewNotice';
            notice.style.cssText = 'position:fixed;left:50%;bottom:18px;transform:translateX(-50%);z-index:99999;padding:9px 14px;border:1px solid rgba(248,113,113,.65);border-radius:12px;background:rgba(20,10,12,.96);color:#fecaca;font:600 11px Inter,Arial,sans-serif;box-shadow:0 8px 28px #0008;pointer-events:none;white-space:nowrap';
            document.body.appendChild(notice);
          }
          notice.textContent = 'PREVIEW MODE — switch is visual only; FiveM resource required';
          notice.style.opacity = '1';
          clearTimeout(previewNoticeTimer);
          previewNoticeTimer = setTimeout(() => { notice.style.opacity = '0'; }, 2400);
        }


        const tabButtons = Array.from(tabsEl.querySelectorAll('.dance-tab'));

        const tabCatalog = {
          main: [
            { id: 'quick_heal_clean', label: '1. Quick Heal & Clean', enabled: false },
            { id: 'revive_switch_script', label: '2. Revive Switch Script', enabled: false },
            { id: 'txtp_waypoint', label: '3. TxTP to Waypoint', enabled: false },
            { id: 'txnoclip', label: '4. TxNoclip', enabled: false },
            { id: 'native_godmode', label: '5. Native Godmode', enabled: false },
            { id: 'txrepair', label: '6. TxRepair', enabled: false },
            { id: 'toggle_hud_overlay', label: '7. Toggle HUD Overlay', enabled: false }
          ],
          self: [
            { id: 'self_godmode', label: '1. Godmode', enabled: false },
            { id: 'self_godmode_2', label: '2. Godmode 2', enabled: false },
            { id: 'self_super_godmode', label: '3. Super Godmode', enabled: false },
            { id: 'self_super_jump', label: '4. Super Jump', enabled: false },
            { id: 'self_super_punch', label: '5. Super Punch', enabled: false },
            { id: 'self_invisibility', label: '6. Invisibility', enabled: false },
            { id: 'self_noclip', label: '7. Noclip', enabled: false },
            { id: 'self_infinite_stamina', label: '8. Infinite Stamina', enabled: false },
            { id: 'self_revive_slide_native', label: '9. Revive Slide Native', enabled: false },
            { id: 'self_revive_slide_script', label: '10. Revive Slide Script', enabled: false },
            { id: 'self_solo_session', label: '11. Solo Session', enabled: false },
            { id: 'self_anti_carry', label: '12. Anti Carry', enabled: false },
            { id: 'self_anti_bring', label: '13. Anti Bring', enabled: false },
            { id: 'self_anti_freeze', label: '14. Anti Freeze', enabled: false },
            { id: 'self_anti_spectate', label: '15. Anti Spectate', enabled: false }
          ],
          combat: [
            { id: 'combat_anti_godmode', label: '1. Anti Godmode', enabled: false },
            { id: 'combat_anti_aim', label: '2. Anti Aim', enabled: false },
            { id: 'combat_kill_anti', label: '3. Kill Anti', enabled: false },
            { id: 'combat_passive_mode', label: '4. Passive Mode', enabled: false },
            { id: 'combat_kill_passive_mode', label: '5. Kill Passive Mode', enabled: false },
            { id: 'combat_anti_head', label: '6. Anti Head', enabled: false },
            { id: 'combat_kill_anti_head', label: '7. Kill Anti Head', enabled: false },
            { id: 'combat_bypass_safe_zone', label: '8. Bypass Safe Zone', enabled: false },
            { id: 'combat_kill_player', label: '9. Kill Player', enabled: false },
            { id: 'combat_damage_multiplier', label: '10. Damage Multiplier', enabled: false },
            { id: 'combat_one_tap', label: '11. 1Tap', enabled: false }
          ],
          online: [
            { id: 'online_select_unselect', label: '1. Select / Unselect Player', enabled: false },
            { id: 'online_player_names_ids', label: '2. Show Player Name & ID', enabled: false },
            { id: 'online_delete_vehicle', label: '3. Delete Vehicle', enabled: false },
            { id: 'online_unseat_vehicle', label: '4. Unseat Vehicle', enabled: false },
            { id: 'online_kill_engine', label: '5. Kill Engine', enabled: false },
            { id: 'online_launch_vehicle', label: '6. Launch Vehicle', enabled: false },
            { id: 'online_launch_player', label: '7. Launch Player', enabled: false },
            { id: 'online_kill_player', label: '8. Kill Player', enabled: false },
            { id: 'online_spectate', label: '9. Spectate', enabled: false }
          ],
          txmenu: [
            { id: 'tx_godmode', label: '1. TxGodmode', enabled: false },
            { id: 'tx_noclip', label: '2. TxNoclip', enabled: false },
            { id: 'tx_superjump', label: '3. TxSuperJump', enabled: false },
            { id: 'tx_repaircar', label: '4. TxRepairCar', enabled: false },
            { id: 'tx_tp_waypoint', label: '5. TxTP to Waypoint', enabled: false }
          ],
          vehicle: [
            { id: 'vehicle_repair_car', label: '1. Repair Car', enabled: false },
            { id: 'vehicle_full_upgrades', label: '2. Full Upgrades', enabled: false },
            { id: 'vehicle_burst_wheel', label: '3. Burst Wheel', enabled: false },
            { id: 'vehicle_fly_toggle', label: '4. Fly Vehicle Toggle', enabled: false },
            { id: 'vehicle_easy_drive', label: '5. Easy Drive', enabled: false },
            { id: 'vehicle_v12_engine', label: '6. V12 Engine', enabled: false },
            { id: 'vehicle_turbo', label: '7. Turbo', enabled: false },
            { id: 'vehicle_godmode_car', label: '8. Godmode Car', enabled: false }
          ]
        };

        let currentTabIndex = 0;
        let selectedRowIndex = 0;

        function sendNui(eventName, payload) {
          if (typeof GetParentResourceName !== 'function') return;
          try {
            const resName = GetParentResourceName();
            fetch(`https://${resName}/${eventName}`, {
              method: 'POST',
              headers: { 'Content-Type': 'application/json; charset=UTF-8' },
              body: JSON.stringify(payload || {})
            }).catch(() => {});
          } catch (_) {}
        }

        function setVisible(forceState) {
          if (!menuEl) return;
          const isHidden = menuEl.classList.contains('menu-hidden');
          const nextVisible = typeof forceState === 'boolean' ? forceState : isHidden;
          menuEl.classList.toggle('menu-hidden', !nextVisible);
          sendNui('okazakiVisibility', { visible: nextVisible });
        }

        function getCurrentItems() {
          const tabKey = tabButtons[currentTabIndex]?.dataset.tab || 'main';
          return tabCatalog[tabKey] || [];
        }

        function updateSelectionHighlight(scrollIntoView) {
          const rowEls = Array.from(rowsEl.querySelectorAll('.dance-row'));
          rowEls.forEach((row, idx) => {
            row.classList.toggle('is-selected', idx === selectedRowIndex);
            if (scrollIntoView && idx === selectedRowIndex) {
              row.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
            }
          });
        }

        function renderRows() {
          const items = getCurrentItems();
          if (selectedRowIndex >= items.length) {
            selectedRowIndex = 0;
          }

          rowsEl.innerHTML = '';
          items.forEach((item, idx) => {
            const row = document.createElement('div');
            row.className = `dance-row px-3.5 py-2.5 flex items-center justify-between gap-3 cursor-pointer ${
              idx === selectedRowIndex ? 'is-selected' : ''
            }`;

            const title = document.createElement('span');
            title.className = 'text-xs font-medium text-zinc-100 truncate';
            title.textContent = item.label;

            const toggleBtn = document.createElement('button');
            toggleBtn.type = 'button';
            toggleBtn.role = 'switch';
            toggleBtn.className = 'toggle-pill cursor-pointer';
            toggleBtn.setAttribute('aria-checked', String(Boolean(item.enabled)));
            toggleBtn.setAttribute('aria-label', item.label);

            const knob = document.createElement('span');
            knob.className = 'toggle-knob';
            toggleBtn.appendChild(knob);

            const toggleHandler = (ev) => {
              if (ev) ev.stopPropagation();
              selectedRowIndex = idx;
              item.enabled = !item.enabled;
              toggleBtn.setAttribute('aria-checked', String(item.enabled));
              updateSelectionHighlight(false);
              sendNui('okazakiToggle', {
                tab: tabButtons[currentTabIndex]?.dataset.tab || 'main',
                id: item.id,
                option: item.label,
                enabled: item.enabled
              });
            };

            toggleBtn.addEventListener('click', toggleHandler);
            row.addEventListener('pointerenter', () => {
              selectedRowIndex = idx;
              updateSelectionHighlight(false);
            });
            row.addEventListener('click', toggleHandler);

            row.appendChild(title);
            row.appendChild(toggleBtn);
            rowsEl.appendChild(row);
          });
        }

        function selectTab(tabOrIndex) {
          let nextIdx = 0;
          if (typeof tabOrIndex === 'number') {
            nextIdx = ((tabOrIndex % tabButtons.length) + tabButtons.length) % tabButtons.length;
          } else if (typeof tabOrIndex === 'string') {
            const found = tabButtons.findIndex((b) => b.dataset.tab === tabOrIndex.toLowerCase());
            nextIdx = found >= 0 ? found : 0;
          }

          currentTabIndex = nextIdx;
          selectedRowIndex = 0;

          tabButtons.forEach((btn, idx) => {
            btn.classList.toggle('is-active', idx === currentTabIndex);
          });

          const activeBtn = tabButtons[currentTabIndex];
          if (activeBtn) {
            activeBtn.scrollIntoView({ behavior: 'smooth', inline: 'center', block: 'nearest' });
          }

          if (progressEl) {
            const pct = Math.max(18, Math.round(((currentTabIndex + 1) / tabButtons.length) * 100));
            progressEl.style.width = `${pct}%`;
          }

          renderRows();
        }

        function moveSelection(delta) {
          const items = getCurrentItems();
          if (!items.length) return;
          selectedRowIndex = ((selectedRowIndex + delta) % items.length + items.length) % items.length;
          updateSelectionHighlight(true);
        }

        function toggleSelectedItem() {
          const items = getCurrentItems();
          const item = items[selectedRowIndex];
          if (!item) return;
          item.enabled = !item.enabled;
          renderRows();
          sendNui('okazakiToggle', {
            tab: tabButtons[currentTabIndex]?.dataset.tab || 'main',
            id: item.id,
            option: item.label,
            enabled: item.enabled
          });
        }

        tabButtons.forEach((btn, idx) => {
          btn.addEventListener('click', () => selectTab(idx));
        });

        if (f9BadgeBtn) {
          f9BadgeBtn.addEventListener('click', () => setVisible());
        }

        if (f9CloseBtn) {
          f9CloseBtn.addEventListener('click', () => setVisible(false));
        }

        window.addEventListener('message', (event) => {
          const data = event && event.data;
          if (!data || typeof data !== 'object') return;

          if (data.action === 'toggleMenu') {
            setVisible(typeof data.visible === 'boolean' ? data.visible : undefined);
          } else if (data.action === 'selectTab') {
            selectTab(data.tab ?? 0);
          } else if (data.action === 'nextTab') {
            selectTab(currentTabIndex + 1);
          } else if (data.action === 'prevTab') {
            selectTab(currentTabIndex - 1);
          } else if (data.action === 'moveUp') {
            moveSelection(-1);
          } else if (data.action === 'moveDown') {
            moveSelection(1);
          } else if (data.action === 'selectItem') {
            toggleSelectedItem();
          }
        });

        window.addEventListener('keydown', (event) => {
          if (event.key === 'F9') {
            event.preventDefault();
            setVisible();
            return;
          }

          if (menuEl && menuEl.classList.contains('menu-hidden')) return;

          if (event.key === 'ArrowRight') {
            event.preventDefault();
            selectTab(currentTabIndex + 1);
          } else if (event.key === 'ArrowLeft') {
            event.preventDefault();
            selectTab(currentTabIndex - 1);
          } else if (event.key === 'ArrowDown') {
            event.preventDefault();
            moveSelection(1);
          } else if (event.key === 'ArrowUp') {
            event.preventDefault();
            moveSelection(-1);
          } else if (event.key === 'Enter') {
            event.preventDefault();
            toggleSelectedItem();
          }
        });

        selectTab(0);
      } catch (err) {
        console.error('OKAZAKI DANCE menu error:', err);
      }
    })();

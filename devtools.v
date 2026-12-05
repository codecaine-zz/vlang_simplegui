module simplegui

import strings

// ControlDebugSnapshot captures live inspection metadata for a single SimpleWindow control.
pub struct ControlDebugSnapshot {
pub mut:
	name             string
	kind             string
	label            string
	value            string
	visible          bool
	enabled          bool
	width            int
	height           int
	font_size        int
	alignment        string
	expand_fill      bool
	error_text       string
	dirty            bool
	background_color string
	font_color       string
	found            bool
}

// DevToolsSnapshot captures a full diagnostic snapshot of a SimpleWindow, its controls, state_store, and WCAG contrast.
pub struct DevToolsSnapshot {
pub mut:
	window_title     string
	window_width     int
	window_height    int
	theme_name       string
	controls         []ControlDebugSnapshot
	state_keys       []string
	state_values     map[string]string
	contrast_items   []ThemeContrastItem
	aa_passed        int
	aaa_passed       int
	contrast_total   int
	contrast_summary string
	dirty_count      int
}

@[heap]
struct DevToolsInspectorState {
mut:
	target           &SimpleWindow = unsafe { nil }
	snapshot         DevToolsSnapshot
	filtered         []ControlDebugSnapshot
	selected_control string
	search_query     string
	highlight_on     bool = true
	state_keys       []string
}

// enable_devtools registers the Cmd+Opt+I shortcut and command palette entry to launch the live UI DevTools Inspector.
pub fn (win &SimpleWindow) enable_devtools() &SimpleWindow {
	win.register_command('devtools.inspect', 'Open UI DevTools Inspector', 'Cmd+Opt+I',
		'Inspect controls, box model, state_store, and WCAG contrast', fn (mut w SimpleWindow) {
			w.open_devtools()
		})
	return win
}

// inspect_control_info returns a detailed ControlDebugSnapshot for the named control.
pub fn (win &SimpleWindow) inspect_control_info(name string) ControlDebugSnapshot {
	idx := win.find_control(name)
	if idx < 0 {
		return ControlDebugSnapshot{
			name:  name
			found: false
		}
	}
	entry := win.controls[idx]
	live_value := resolve_control_debug_value(win, entry)
	err_txt := if entry.error_text != '' {
		entry.error_text
	} else {
		win.errors[name] or { '' }
	}
	return ControlDebugSnapshot{
		name:             entry.name
		kind:             entry.kind
		label:            entry.label
		value:            live_value
		visible:          win.get_control_visible(name)
		enabled:          win.get_control_enabled(name)
		width:            entry.width
		height:           entry.height
		font_size:        entry.font_size
		alignment:        entry.alignment
		expand_fill:      entry.expand_fill
		error_text:       err_txt
		dirty:            win.is_control_dirty(name)
		background_color: entry.background_color
		font_color:       entry.font_color
		found:            true
	}
}

fn resolve_control_debug_value(win &SimpleWindow, entry ControlEntry) string {
	if entry.kind in ['checkbox', 'switch', 'spinner'] {
		if win.window_info != unsafe { nil } {
			return win.get_bool(entry.name).str()
		}
		return entry.checked.str()
	}
	if entry.kind in ['number', 'slider', 'vertical_slider', 'progress', 'levelindicator', 'stepper',
		'knob'] {
		return win.get_number_value(entry.name).str()
	}
	return win.get_value(entry.name)
}

fn resolve_effective_theme(win &SimpleWindow) Theme {
	mut t := win.theme
	if t.name == '' {
		if win.background_color != '' {
			t.background_color = win.background_color
		}
		if win.font_color != '' {
			t.font_color = win.font_color
		}
	}
	return normalize_theme(t)
}

// collect_devtools_snapshot gathers all controls, sorted state_store keys, active theme, and WCAG contrast audit metrics.
pub fn (win &SimpleWindow) collect_devtools_snapshot() DevToolsSnapshot {
	mut controls := []ControlDebugSnapshot{cap: win.controls.len}
	mut dirty_count := 0
	for ctrl in win.controls {
		info := win.inspect_control_info(ctrl.name)
		if info.dirty {
			dirty_count++
		}
		controls << info
	}

	mut state_keys := []string{cap: win.state_store.len}
	mut state_values := map[string]string{}
	for k, v in win.state_store {
		state_keys << k
		state_values[k] = v
	}
	state_keys.sort()

	eff_theme := resolve_effective_theme(win)
	contrast_items := audit_theme_contrast(eff_theme)
	mut aa_passed := 0
	mut aaa_passed := 0
	for item in contrast_items {
		if item.aa {
			aa_passed++
		}
		if item.aaa {
			aaa_passed++
		}
	}
	total := contrast_items.len
	summary := '${aa_passed}/${total} AA, ${aaa_passed}/${total} AAA'

	return DevToolsSnapshot{
		window_title:     win.title
		window_width:     win.width
		window_height:    win.height
		theme_name:       eff_theme.name
		controls:         controls
		state_keys:       state_keys
		state_values:     state_values
		contrast_items:   contrast_items
		aa_passed:        aa_passed
		aaa_passed:       aaa_passed
		contrast_total:   total
		contrast_summary: summary
		dirty_count:      dirty_count
	}
}

// filter_devtools_controls filters control snapshots by case-insensitive substring against name, kind, label, value, or error_text.
pub fn filter_devtools_controls(controls []ControlDebugSnapshot, query string) []ControlDebugSnapshot {
	q := query.trim_space().to_lower()
	if q == '' {
		return controls.clone()
	}
	mut out := []ControlDebugSnapshot{}
	for ctrl in controls {
		if ctrl.name.to_lower().contains(q) || ctrl.kind.to_lower().contains(q)
			|| ctrl.label.to_lower().contains(q) || ctrl.value.to_lower().contains(q)
			|| ctrl.error_text.to_lower().contains(q) {
			out << ctrl
		}
	}
	return out
}

// format_control_box_model formats a human-readable box-model and style readout for a control snapshot.
pub fn format_control_box_model(info ControlDebugSnapshot, win_padding int, win_spacing int) string {
	if !info.found {
		return 'No control selected.\nSelect a control from the left list to inspect its box model.'
	}
	w_str := if info.width > 0 { '${info.width}px' } else { 'auto' }
	h_str := if info.height > 0 { '${info.height}px' } else { 'auto' }
	align_str := if info.alignment != '' { info.alignment } else { 'default' }
	bg_str := if info.background_color != '' { info.background_color } else { 'theme-default' }
	fg_str := if info.font_color != '' { info.font_color } else { 'theme-default' }
	err_str := if info.error_text != '' { info.error_text } else { 'none' }

	mut sb := strings.new_builder(256)
	sb.write_string('+-- Container (padding: ${win_padding}px, spacing: ${win_spacing}px) ---------------+\n')
	sb.write_string('|  +-- [${info.kind}] ${info.name} ----------------------------+\n')
	sb.write_string('|  |  Size: ${w_str} x ${h_str}  |  Align: ${align_str}  |  Expand: ${info.expand_fill}  |\n')
	sb.write_string('|  |  Visible: ${info.visible}  |  Enabled: ${info.enabled}  |  Dirty: ${info.dirty}       |\n')
	sb.write_string('|  |  BG: ${bg_str}  |  FG: ${fg_str}  |  Error: ${err_str}\n')
	sb.write_string('|  +------------------------------------------------------+\n')
	sb.write_string('+---------------------------------------------------------+')
	return sb.str()
}

fn format_control_list_items(controls []ControlDebugSnapshot) []string {
	mut items := []string{cap: controls.len}
	for ctrl in controls {
		mut markers := ''
		if !ctrl.visible {
			markers += ' [hidden]'
		}
		if !ctrl.enabled {
			markers += ' [disabled]'
		}
		if ctrl.dirty {
			markers += ' *'
		}
		if ctrl.error_text != '' {
			markers += ' [!]'
		}
		items << '${ctrl.name}  [${ctrl.kind}]${markers}'
	}
	return items
}

fn build_control_props_rows(info ControlDebugSnapshot) [][]string {
	if !info.found {
		return [['Status', 'No control selected']]
	}
	w_str := if info.width > 0 { '${info.width} px' } else { 'auto' }
	h_str := if info.height > 0 { '${info.height} px' } else { 'auto' }
	fs_str := if info.font_size > 0 { '${info.font_size} pt' } else { 'system' }
	align_str := if info.alignment != '' { info.alignment } else { 'default' }
	bg_str := if info.background_color != '' { info.background_color } else { 'theme-default' }
	fg_str := if info.font_color != '' { info.font_color } else { 'theme-default' }
	err_str := if info.error_text != '' { info.error_text } else { '-' }
	return [
		['name', info.name],
		['kind', info.kind],
		['label', info.label],
		['value', info.value],
		['visible', info.visible.str()],
		['enabled', info.enabled.str()],
		['width / height', '${w_str} / ${h_str}'],
		['alignment', align_str],
		['expand_fill', info.expand_fill.str()],
		['dirty', info.dirty.str()],
		['error_text', err_str],
		['background_color', bg_str],
		['font_color', fg_str],
		['font_size', fs_str],
	]
}

fn build_state_store_rows(snap DevToolsSnapshot) [][]string {
	if snap.state_keys.len == 0 {
		return [['(empty)', 'No state_store entries']]
	}
	mut rows := [][]string{cap: snap.state_keys.len}
	for k in snap.state_keys {
		rows << [k, snap.state_values[k] or { '' }]
	}
	return rows
}

fn build_wcag_rows(snap DevToolsSnapshot) [][]string {
	mut rows := [][]string{cap: snap.contrast_items.len}
	for item in snap.contrast_items {
		grade := if item.aaa {
			'AAA PASS'
		} else if item.aa {
			'AA PASS'
		} else {
			'FAIL'
		}
		rows << [short_contrast_label(item.label), '${item.ratio:.2}:1', grade]
	}
	return rows
}

fn contrast_badge_style(item ThemeContrastItem) string {
	if item.aaa {
		return 'success'
	}
	if item.aa {
		return 'info'
	}
	return 'danger'
}

fn short_contrast_label(label string) string {
	return match label {
		'Body Text vs Background' { 'Body/BG' }
		'Body Text vs Card Surface' { 'Body/Card' }
		'Primary Accent vs Background' { 'Accent/BG' }
		'Primary Accent vs Card Surface' { 'Accent/Card' }
		'Danger Token vs Card Surface' { 'Danger' }
		'Success Token vs Card Surface' { 'Success' }
		else { label }
	}
}

fn refresh_devtools_ui(mut st DevToolsInspectorState, mut dw SimpleWindow) {
	if st.target == unsafe { nil } {
		return
	}
	st.snapshot = st.target.collect_devtools_snapshot()
	st.filtered = filter_devtools_controls(st.snapshot.controls, st.search_query)
	st.state_keys = st.snapshot.state_keys.clone()

	mut sel_idx := -1
	for i, c in st.filtered {
		if c.name == st.selected_control {
			sel_idx = i
			break
		}
	}
	if sel_idx < 0 && st.filtered.len > 0 {
		sel_idx = 0
		st.selected_control = st.filtered[0].name
	} else if st.filtered.len == 0 {
		st.selected_control = ''
	}

	dw.update_list_items('devtools_controls_list', format_control_list_items(st.filtered))
	if sel_idx >= 0 {
		dw.set_list_selected('devtools_controls_list', sel_idx)
	}
	dw.set_text('devtools_controls_count_lbl', 'Showing ${st.filtered.len} / ${st.snapshot.controls.len} controls (dirty: ${st.snapshot.dirty_count})')

	update_selected_control_panels(mut st, mut dw)

	dw.set_table_rows('devtools_state_table', build_state_store_rows(st.snapshot))
	dw.set_table_rows('devtools_wcag_table', build_wcag_rows(st.snapshot))
}

fn update_selected_control_panels(mut st DevToolsInspectorState, mut dw SimpleWindow) {
	if st.target == unsafe { nil } || st.selected_control == '' {
		empty_info := ControlDebugSnapshot{
			found: false
		}
		dw.set_text('devtools_selected_header', 'Selected: (none)')
		dw.set_text('devtools_box_model_view', format_control_box_model(empty_info, 0, 0))
		dw.set_table_rows('devtools_props_table', build_control_props_rows(empty_info))
		return
	}
	info := st.target.inspect_control_info(st.selected_control)
	dw.set_text('devtools_selected_header', 'Selected: ${info.name} [${info.kind}]')
	dw.set_text('devtools_box_model_view', format_control_box_model(info, st.target.padding,
		st.target.spacing))
	dw.set_table_rows('devtools_props_table', build_control_props_rows(info))
}

// build_devtools_window constructs and populates the DevTools Inspector SimpleWindow for `target` without starting its run loop.
pub fn build_devtools_window(target &SimpleWindow) &SimpleWindow {
	snap := target.collect_devtools_snapshot()
	eff_theme := resolve_effective_theme(target)

	mut st := &DevToolsInspectorState{
		target:       unsafe { &SimpleWindow(target) }
		snapshot:     snap
		filtered:     snap.controls.clone()
		highlight_on: true
		state_keys:   snap.state_keys.clone()
	}
	if st.filtered.len > 0 {
		st.selected_control = st.filtered[0].name
	}

	win_title := if snap.window_title != '' {
		'SimpleGUI DevTools — ${snap.window_title}'
	} else {
		'SimpleGUI DevTools Inspector'
	}
	mut dw := new_simple_window(win_title, 1120, 780)
	dw.auto_save_state = false
	dw.set_padding(12)
	dw.set_spacing(8)
	dw.apply_theme(eff_theme)

	// Top header strip
	dw.begin_row('devtools_header_row')
	dw.add_badge('devtools_title_badge', 'UI DEVTOOLS // CMD+OPT+I', 'info')
	dw.add_badge('devtools_theme_badge', 'Theme: ${snap.theme_name}', 'info')
	wcag_style := if snap.aa_passed == snap.contrast_total { 'success' } else { 'warning' }
	dw.add_badge('devtools_wcag_summary_badge', 'WCAG ${snap.contrast_summary}', wcag_style)
	dw.add_switch('devtools_highlight_toggle', 'Highlight Control', true)
	dw.add_button('devtools_refresh_btn', 'Refresh Snapshot')
	dw.end_row()

	// Main workspace row: Left Controls Tree + Right Inspector & State/WCAG Panels
	dw.begin_row('devtools_main_row')

	// Left pane: Searchable control list
	dw.begin_group_box('devtools_controls_group', 'Controls Tree (Searchable)')
	dw.begin_row('devtools_search_row')
	dw.add_input('devtools_search_input', '')
	dw.set_placeholder('devtools_search_input', 'Search name, kind, value...')
	dw.set_control_width('devtools_search_input', 220)
	dw.add_button('devtools_clear_search_btn', 'Clear')
	dw.set_control_width('devtools_clear_search_btn', 64)
	dw.end_row()

	dw.add_label('devtools_controls_count_lbl', 'Showing ${st.filtered.len} / ${snap.controls.len} controls (dirty: ${snap.dirty_count})')
	dw.add_list_box('devtools_controls_list', format_control_list_items(st.filtered))
	dw.set_control_width('devtools_controls_list', 310)
	dw.set_control_height('devtools_controls_list', 485)
	if st.filtered.len > 0 {
		dw.set_list_selected('devtools_controls_list', 0)
	}

	dw.begin_row('devtools_ctrl_actions_row')
	dw.add_button('devtools_flash_btn', 'Highlight')
	dw.add_button('devtools_toggle_vis_btn', 'Visibility')
	dw.add_button('devtools_toggle_en_btn', 'Enabled')
	dw.end_row()
	dw.end_group_box()

	// Right pane: Box-Model/Props + Bottom State/WCAG row (group box avoids flex_box width lock inside horizontal row)
	dw.begin_group_box_with_config('devtools_right_col', GroupConfig{
		title:        ''
		border:       false
		padding:      0
		show_caption: false
	})

	// Box-model & Property Inspector
	dw.begin_group_box('devtools_boxmodel_group', 'Box-Model & Property Inspector')
	initial_info := if st.selected_control != '' {
		target.inspect_control_info(st.selected_control)
	} else {
		ControlDebugSnapshot{
			found: false
		}
	}
	header_txt := if initial_info.found {
		'Selected: ${initial_info.name} [${initial_info.kind}]'
	} else {
		'Selected: (none)'
	}
	dw.add_label('devtools_selected_header', header_txt)
	dw.add_textarea('devtools_box_model_view', format_control_box_model(initial_info,
		target.padding, target.spacing))
	dw.set_control_width('devtools_box_model_view', 710)
	dw.set_control_height('devtools_box_model_view', 112)
	dw.set_control_font_name('devtools_box_model_view', 'Menlo')
	dw.set_control_font_size('devtools_box_model_view', 11)

	dw.add_table('devtools_props_table', ['Property', 'Value'])
	dw.set_control_width('devtools_props_table', 710)
	dw.set_control_height('devtools_props_table', 175)
	dw.set_table_rows('devtools_props_table', build_control_props_rows(initial_info))
	dw.end_group_box()

	// Bottom row: state_store viewer/editor + WCAG contrast panel
	dw.begin_row('devtools_bottom_row')

	// Live state_store viewer & editor
	dw.begin_group_box('devtools_state_group', 'Live state_store Viewer & Editor')
	dw.add_table('devtools_state_table', ['Key', 'Value'])
	dw.set_control_width('devtools_state_table', 345)
	dw.set_control_height('devtools_state_table', 145)
	dw.set_table_rows('devtools_state_table', build_state_store_rows(snap))

	dw.begin_row('devtools_state_edit_row')
	init_key := if st.state_keys.len > 0 { st.state_keys[0] } else { '' }
	init_val := if init_key != '' { snap.state_values[init_key] or { '' } } else { '' }
	dw.add_input('devtools_state_key_input', init_key)
	dw.set_placeholder('devtools_state_key_input', 'state key')
	dw.set_control_width('devtools_state_key_input', 95)
	dw.add_input('devtools_state_val_input', init_val)
	dw.set_placeholder('devtools_state_val_input', 'value')
	dw.set_control_width('devtools_state_val_input', 105)
	dw.add_button('devtools_state_set_btn', 'Set')
	dw.set_control_width('devtools_state_set_btn', 48)
	dw.add_button('devtools_state_del_btn', 'Del')
	dw.set_control_width('devtools_state_del_btn', 48)
	dw.end_row()
	dw.end_group_box()

	// WCAG Contrast Badge Panel
	dw.begin_group_box('devtools_wcag_group', 'WCAG 2.1 Contrast Audit')
	if snap.contrast_items.len >= 4 {
		dw.begin_row('devtools_wcag_badges_row_1')
		for i in 0 .. 2 {
			item := snap.contrast_items[i]
			grade := if item.aaa {
				'AAA'
			} else if item.aa {
				'AA'
			} else {
				'FAIL'
			}
			dw.add_badge('devtools_wcag_badge_${i}', '${short_contrast_label(item.label)} ${item.ratio:.1}:1 ${grade}',
				contrast_badge_style(item))
		}
		dw.end_row()
		dw.begin_row('devtools_wcag_badges_row_2')
		for i in 2 .. 4 {
			item := snap.contrast_items[i]
			grade := if item.aaa {
				'AAA'
			} else if item.aa {
				'AA'
			} else {
				'FAIL'
			}
			dw.add_badge('devtools_wcag_badge_${i}', '${short_contrast_label(item.label)} ${item.ratio:.1}:1 ${grade}',
				contrast_badge_style(item))
		}
		dw.end_row()
	}
	dw.add_table('devtools_wcag_table', ['Pair', 'Ratio', 'Level'])
	dw.set_control_width('devtools_wcag_table', 340)
	dw.set_control_height('devtools_wcag_table', 120)
	dw.set_table_rows('devtools_wcag_table', build_wcag_rows(snap))
	dw.end_group_box()

	dw.end_row() // devtools_bottom_row
	dw.end_group_box() // devtools_right_col
	dw.end_row() // devtools_main_row

	dw.set_status('DevTools Ready | ${snap.controls.len} controls | ${snap.state_keys.len} state keys | Theme: ${snap.theme_name} (${snap.contrast_summary})')

	// Interactive event wiring
	dw.on_change('devtools_search_input', fn [mut st] (mut w SimpleWindow, query string) {
		st.search_query = query
		refresh_devtools_ui(mut st, mut w)
		w.set_status('Filter "${query}": ${st.filtered.len} / ${st.snapshot.controls.len} controls matched')
	})

	dw.on_click('devtools_clear_search_btn', fn [mut st] (mut w SimpleWindow) {
		st.search_query = ''
		w.set_text('devtools_search_input', '')
		refresh_devtools_ui(mut st, mut w)
		w.set_status('Cleared control search filter')
	})

	dw.on_change('devtools_controls_list', fn [mut st] (mut w SimpleWindow, idx_str string) {
		idx := idx_str.trim_space().int()
		if idx >= 0 && idx < st.filtered.len {
			st.selected_control = st.filtered[idx].name
			update_selected_control_panels(mut st, mut w)
			if st.highlight_on && st.target != unsafe { nil } {
				st.target.highlight_control(st.selected_control, 3000)
			}
			w.set_status('Inspecting control "${st.selected_control}"')
		}
	})

	dw.on_change('devtools_highlight_toggle', fn [mut st] (mut w SimpleWindow, val string) {
		st.highlight_on = (val == 'true' || val == '1')
		if st.highlight_on && st.selected_control != '' && st.target != unsafe { nil } {
			st.target.highlight_control(st.selected_control, 3000)
			w.set_status('Highlight ON for "${st.selected_control}"')
		} else {
			w.set_status('Highlight Control toggled ${if st.highlight_on { 'ON' } else { 'OFF' }}')
		}
	})

	dw.on_click('devtools_flash_btn', fn [mut st] (mut w SimpleWindow) {
		if st.selected_control != '' && st.target != unsafe { nil } {
			st.target.highlight_control(st.selected_control, 2500)
			st.target.flash_control(st.selected_control)
			w.set_status('Highlighted "${st.selected_control}" on target window')
		}
	})

	dw.on_click('devtools_toggle_vis_btn', fn [mut st] (mut w SimpleWindow) {
		if st.selected_control != '' && st.target != unsafe { nil } {
			curr := st.target.get_control_visible(st.selected_control)
			st.target.set_control_visible(st.selected_control, !curr)
			refresh_devtools_ui(mut st, mut w)
			w.set_status('Set "${st.selected_control}".visible = ${!curr}')
		}
	})

	dw.on_click('devtools_toggle_en_btn', fn [mut st] (mut w SimpleWindow) {
		if st.selected_control != '' && st.target != unsafe { nil } {
			curr := st.target.get_control_enabled(st.selected_control)
			st.target.set_control_enabled(st.selected_control, !curr)
			refresh_devtools_ui(mut st, mut w)
			w.set_status('Set "${st.selected_control}".enabled = ${!curr}')
		}
	})

	dw.on_click('devtools_refresh_btn', fn [mut st] (mut w SimpleWindow) {
		refresh_devtools_ui(mut st, mut w)
		w.set_status('Refreshed DevTools snapshot (${st.snapshot.controls.len} controls, ${st.snapshot.state_keys.len} state keys)')
	})

	dw.on_table_select('devtools_state_table', fn [mut st] (mut w SimpleWindow, row_str string) {
		row_idx := row_str.trim_space().int()
		if row_idx >= 0 && row_idx < st.state_keys.len {
			key := st.state_keys[row_idx]
			val := st.snapshot.state_values[key] or { '' }
			w.set_text('devtools_state_key_input', key)
			w.set_text('devtools_state_val_input', val)
			w.set_status('Selected state_store["${key}"]')
		}
	})

	dw.on_click('devtools_state_set_btn', fn [mut st] (mut w SimpleWindow) {
		key := w.get_text('devtools_state_key_input').trim_space()
		val := w.get_text('devtools_state_val_input')
		if key != '' && st.target != unsafe { nil } {
			st.target.set_state(key, val)
			refresh_devtools_ui(mut st, mut w)
			w.set_status('Updated state_store["${key}"] = "${val}"')
		}
	})

	dw.on_click('devtools_state_del_btn', fn [mut st] (mut w SimpleWindow) {
		key := w.get_text('devtools_state_key_input').trim_space()
		if key != '' && st.target != unsafe { nil } {
			st.target.remove_state(key)
			w.set_text('devtools_state_key_input', '')
			w.set_text('devtools_state_val_input', '')
			refresh_devtools_ui(mut st, mut w)
			w.set_status('Removed state_store["${key}"]')
		}
	})

	return dw
}

// open_devtools opens the live UI DevTools Inspector window for `win` and returns the inspector window reference.
pub fn (win &SimpleWindow) open_devtools() &SimpleWindow {
	mut inspector := build_devtools_window(win)
	if win.window_info != unsafe { nil } {
		inspector.run()
	}
	return inspector
}

module simplegui

import json2

// =============================================================================
// Internal Registry for UI Primitives (no state.v modifications required)
// =============================================================================

struct PrimitivesRegistry {
mut:
	overlays       map[string]&SimpleWindow
	virtual_tables map[string]&VirtualTableState
	dock_spaces    map[string]&DockWorkspaceState
	palette_states map[string]&CommandPaletteState
}

fn get_primitives_registry() &PrimitivesRegistry {
	unsafe {
		mut static reg := &PrimitivesRegistry(nil)
		if reg == nil {
			reg = &PrimitivesRegistry{
				overlays:       map[string]&SimpleWindow{}
				virtual_tables: map[string]&VirtualTableState{}
				dock_spaces:    map[string]&DockWorkspaceState{}
				palette_states: map[string]&CommandPaletteState{}
			}
		}
		return reg
	}
}

fn primitives_win_key(win &SimpleWindow) string {
	return '${usize(voidptr(win))}'
}

fn format_thousands(n int) string {
	if n < 0 {
		return '-${format_thousands(-n)}'
	}
	s := n.str()
	if s.len <= 3 {
		return s
	}
	mut out := []u8{cap: s.len + s.len / 3}
	for i, ch in s.bytes() {
		if i > 0 && (s.len - i) % 3 == 0 {
			out << `,`
		}
		out << ch
	}
	return out.bytestr()
}

fn new_headless_child_window(title string, width int, height int, theme Theme) &SimpleWindow {
	mut child := &SimpleWindow{
		width:           width
		height:          height
		title:           title
		auto_save_state: false
		theme:           theme
	}
	child.placeholders = map[string]string{}
	child.tooltips = map[string]string{}
	child.errors = map[string]string{}
	child.tree_nodes = map[string][]TreeNode{}
	child.table_rows = map[string][][]string{}
	child.table_columns = map[string][]string{}
	child.table_selected_columns = map[string]int{}
	child.table_column_selection = map[string]bool{}
	child.grid_rows = map[string][][]string{}
	child.grid_headers = map[string][]string{}
	child.grid_selected_rows = map[string]int{}
	child.grid_selected_columns = map[string]int{}
	child.state_store = map[string]string{}
	child.state_listeners = map[string][]StringEventCallback{}
	child.commands = map[string]CommandEntry{}
	child.wizard_pages = map[string][]string{}
	child.wizard_steps = map[string]int{}
	child.crud_bindings = map[string][]string{}
	child.dispatching_events = map[string]bool{}
	return child
}

// =============================================================================
// 1. Composable Popover & Sheet Containers
// =============================================================================

fn (win &SimpleWindow) open_overlay_container(kind string, id string, title string, width int, height int, builder fn (mut SimpleWindow)) &SimpleWindow {
	eff_id := if id.trim_space() != '' { id.trim_space() } else { '${kind}_${win.controls.len}' }
	default_w := if kind == 'popover' { 360 } else { 500 }
	default_h := if kind == 'popover' { 280 } else { 360 }
	w := if width > 0 { width } else { default_w }
	h := if height > 0 { height } else { default_h }

	reg := get_primitives_registry()
	overlay_key := '${primitives_win_key(win)}:${kind}:${eff_id}'
	if existing := reg.overlays[overlay_key] {
		if existing != unsafe { nil } && existing.window_info != unsafe { nil } {
			existing.close()
		}
	}

	mut child := if win.window_info != unsafe { nil } {
		new_simple_window(title, w, h)
	} else {
		new_headless_child_window(title, w, h, win.theme)
	}
	unsafe {
		child.auto_save_state = false
	}

	if win.window_info != unsafe { nil } {
		if win.theme.name != '' {
			child.apply_theme(win.theme)
		}
		if kind == 'popover' {
			child.set_titlebar_visible(false)
			child.set_title_visible(false)
			child.set_resizable(false)
			child.set_minimizable(false)
			child.set_maximizable(false)
			child.set_window_level('floating')
			child.set_vibrancy('popover')
			child.set_corner_radius(12.0)
			child.set_movable_by_window_background(true)
			child.set_padding(12)
			child.set_spacing(8)
		} else {
			child.set_titlebar_visible(true)
			child.set_title_visible(true)
			child.set_resizable(false)
			child.set_minimizable(false)
			child.set_maximizable(false)
			child.set_window_level('modal')
			child.set_corner_radius(14.0)
			child.set_padding(16)
			child.set_spacing(10)
		}
	}

	if kind == 'popover' {
		child.begin_row('__${eff_id}_header')
		if title != '' {
			child.add_label('__${eff_id}_title', title)
		}
		child.add_horizontal_spacer(12)
		child.add_button('__${eff_id}_close', 'Close')
		child.end_row()
		child.add_separator()
		child.on_click('__${eff_id}_close', fn (mut cw SimpleWindow) {
			cw.close()
		})
	}

	child.on_shortcut('escape', fn (mut cw SimpleWindow) {
		cw.close()
	})

	if builder != unsafe { nil } {
		builder(mut child)
	}

	unsafe {
		mut mut_reg := &PrimitivesRegistry(reg)
		mut_reg.overlays[overlay_key] = child
	}

	if win.window_info != unsafe { nil } {
		child.run()
		px := win.get_x()
		py := win.get_y()
		pw := win.get_width()
		if pw > 0 {
			if kind == 'popover' {
				target_x := px + pw - w - 28
				target_y := py + 76
				child.set_position(if target_x > 20 { target_x } else { 20 }, target_y)
			} else {
				target_x := px + (pw - w) / 2
				target_y := py + 40
				child.set_position(if target_x > 20 { target_x } else { 20 }, target_y)
			}
		}
	}
	return child
}

// open_popover opens a floating, composable popover window hosting full interactive SimpleGUI layouts.
pub fn (win &SimpleWindow) open_popover(id string, title string, width int, height int, builder fn (mut SimpleWindow)) &SimpleWindow {
	return win.open_overlay_container('popover', id, title, width, height, builder)
}

// open_sheet opens a modal-style sheet container window positioned over the parent window.
pub fn (win &SimpleWindow) open_sheet(id string, title string, width int, height int, builder fn (mut SimpleWindow)) &SimpleWindow {
	return win.open_overlay_container('sheet', id, title, width, height, builder)
}

// close_popover closes an open popover container by ID if present.
pub fn (win &SimpleWindow) close_popover(id string) &SimpleWindow {
	reg := get_primitives_registry()
	key := '${primitives_win_key(win)}:popover:${id.trim_space()}'
	if child := reg.overlays[key] {
		if child != unsafe { nil } && child.window_info != unsafe { nil } {
			child.close()
		}
		unsafe {
			mut mut_reg := &PrimitivesRegistry(reg)
			mut_reg.overlays.delete(key)
		}
	}
	return win
}

// close_sheet closes an open sheet container by ID if present.
pub fn (win &SimpleWindow) close_sheet(id string) &SimpleWindow {
	reg := get_primitives_registry()
	key := '${primitives_win_key(win)}:sheet:${id.trim_space()}'
	if child := reg.overlays[key] {
		if child != unsafe { nil } && child.window_info != unsafe { nil } {
			child.close()
		}
		unsafe {
			mut mut_reg := &PrimitivesRegistry(reg)
			mut_reg.overlays.delete(key)
		}
	}
	return win
}

// get_popover returns the SimpleWindow handle for an open popover by ID, if registered.
pub fn (win &SimpleWindow) get_popover(id string) ?&SimpleWindow {
	reg := get_primitives_registry()
	key := '${primitives_win_key(win)}:popover:${id.trim_space()}'
	if child := reg.overlays[key] {
		return child
	}
	return none
}

// get_sheet returns the SimpleWindow handle for an open sheet by ID, if registered.
pub fn (win &SimpleWindow) get_sheet(id string) ?&SimpleWindow {
	reg := get_primitives_registry()
	key := '${primitives_win_key(win)}:sheet:${id.trim_space()}'
	if child := reg.overlays[key] {
		return child
	}
	return none
}

// =============================================================================
// 2. Floating Cmd+K Command Palette & Fuzzy Matching
// =============================================================================

struct CommandMatchCandidate {
	cmd   CommandEntry
	score int
}

struct CommandPaletteState {
mut:
	pal_win      &SimpleWindow = unsafe { nil }
	filtered     []CommandEntry
	selected_idx int
}

// fuzzy_match_score checks whether query matches target as a case-insensitive subsequence
// and returns (matched, score) weighted by prefix, substring, consecutive, and word-boundary hits.
pub fn fuzzy_match_score(query string, target string) (bool, int) {
	q_trimmed := query.trim_space().to_lower()
	if q_trimmed == '' {
		return true, 0
	}
	t_lower := target.to_lower()
	if t_lower == q_trimmed {
		return true, 10000
	}
	if idx := t_lower.index(q_trimmed) {
		prefix_bonus := if idx == 0 { 500 } else { 0 }
		return true, 2000 + prefix_bonus - idx * 4
	}

	q_runes := q_trimmed.runes()
	t_runes := t_lower.runes()
	mut qi := 0
	mut score := 0
	mut prev_match := -2

	for ti, tr in t_runes {
		if q_runes[qi] == ` ` {
			qi++
			if qi >= q_runes.len {
				return true, score
			}
		}
		if tr == q_runes[qi] {
			score += 15
			if ti == 0 {
				score += 40
			} else {
				prev := t_runes[ti - 1]
				if prev in [` `, `_`, `-`, `.`, `/`, `:`] {
					score += 35
				}
			}
			if prev_match == ti - 1 {
				score += 25
			} else if prev_match >= 0 {
				score -= (ti - prev_match - 1)
			}
			prev_match = ti
			qi++
			if qi >= q_runes.len {
				return true, score
			}
		}
	}
	return false, -1
}

// fuzzy_match_command evaluates whether a CommandEntry matches the search query across title, id, description, and shortcut.
pub fn fuzzy_match_command(query string, cmd CommandEntry) (bool, int) {
	q := query.trim_space()
	if q == '' {
		return true, 0
	}
	mut matched := false
	mut best := -1000000

	ok_title, s_title := fuzzy_match_score(q, cmd.title)
	if ok_title {
		matched = true
		if s_title + 300 > best {
			best = s_title + 300
		}
	}
	ok_id, s_id := fuzzy_match_score(q, cmd.id)
	if ok_id {
		matched = true
		if s_id + 150 > best {
			best = s_id + 150
		}
	}
	ok_desc, s_desc := fuzzy_match_score(q, cmd.description)
	if ok_desc {
		matched = true
		if s_desc > best {
			best = s_desc
		}
	}
	if cmd.shortcut != '' {
		ok_sc, s_sc := fuzzy_match_score(q, cmd.shortcut)
		if ok_sc {
			matched = true
			if s_sc - 50 > best {
				best = s_sc - 50
			}
		}
	}
	if !matched {
		return false, -1
	}
	return true, best
}

// format_shortcut_badge renders a shortcut string such as "cmd+shift+p" into a compact keycap badge like "⌘⇧P".
pub fn format_shortcut_badge(shortcut string) string {
	norm := normalize_key_shortcut(shortcut)
	if norm == '' {
		return '—'
	}
	parts := norm.split('+')
	mut out := ''
	for p in parts {
		match p {
			'cmd' { out += '⌘' }
			'ctrl' { out += '⌃' }
			'opt' { out += '⌥' }
			'shift' { out += '⇧' }
			'enter', 'return' { out += '↵' }
			'escape', 'esc' { out += 'Esc' }
			'space' { out += 'Space' }
			else { out += p.to_upper() }
		}
	}
	return out
}

// filter_commands returns all registered commands matching query sorted by descending fuzzy relevance score.
pub fn (win &SimpleWindow) filter_commands(query string) []CommandEntry {
	mut cands := []CommandMatchCandidate{}
	for _, cmd in win.commands {
		ok, score := fuzzy_match_command(query, cmd)
		if ok {
			cands << CommandMatchCandidate{
				cmd:   cmd
				score: score
			}
		}
	}
	cands.sort_with_compare(fn (a &CommandMatchCandidate, b &CommandMatchCandidate) int {
		if a.score > b.score {
			return -1
		}
		if a.score < b.score {
			return 1
		}
		if a.cmd.title < b.cmd.title {
			return -1
		}
		if a.cmd.title > b.cmd.title {
			return 1
		}
		return 0
	})
	mut out := []CommandEntry{cap: cands.len}
	for c in cands {
		out << c.cmd
	}
	return out
}

fn command_rows_from_entries(entries []CommandEntry) [][]string {
	mut rows := [][]string{cap: entries.len}
	for cmd in entries {
		rows << [cmd.title, cmd.description, format_shortcut_badge(cmd.shortcut)]
	}
	return rows
}

fn update_command_palette_selection_ui(mut pal SimpleWindow, state &CommandPaletteState) {
	if state.filtered.len == 0 {
		pal.set_hotkey_badge_shortcut('cmd_pal_sel_shortcut', '—', 'No matching commands')
		return
	}
	idx := if state.selected_idx >= 0 && state.selected_idx < state.filtered.len {
		state.selected_idx
	} else {
		0
	}
	cmd := state.filtered[idx]
	badge := format_shortcut_badge(cmd.shortcut)
	pal.set_hotkey_badge_shortcut('cmd_pal_sel_shortcut', badge, cmd.title)
	if pal.has_control('cmd_pal_results') {
		pal.set_table_selected('cmd_pal_results', idx)
	}
}

fn execute_palette_selection(parent &SimpleWindow, mut pal SimpleWindow, state &CommandPaletteState) {
	if state.filtered.len == 0 {
		return
	}
	idx := if state.selected_idx >= 0 && state.selected_idx < state.filtered.len {
		state.selected_idx
	} else {
		0
	}
	cmd := state.filtered[idx]
	pal.close()
	parent.execute_command(cmd.id)
}

// enable_command_palette binds Cmd+K on the window to open the floating Command Palette.
pub fn (win &SimpleWindow) enable_command_palette() &SimpleWindow {
	win.on_shortcut('cmd+k', fn (mut w SimpleWindow) {
		w.open_command_palette()
	})
	return win
}

// open_command_palette opens the floating Cmd+K Command Palette reading win.commands with live fuzzy search.
pub fn (win &SimpleWindow) open_command_palette() &SimpleWindow {
	reg := get_primitives_registry()
	wkey := primitives_win_key(win)
	if existing := reg.palette_states[wkey] {
		if existing != unsafe { nil } && existing.pal_win != unsafe { nil }
			&& existing.pal_win.window_info != unsafe { nil } {
			existing.pal_win.close()
		}
	}

	initial_cmds := win.filter_commands('')
	mut state := &CommandPaletteState{
		filtered:     initial_cmds
		selected_idx: 0
	}

	mut pal := if win.window_info != unsafe { nil } {
		new_simple_window('Command Palette', 620, 410)
	} else {
		new_headless_child_window('Command Palette', 620, 410, win.theme)
	}
	unsafe {
		pal.auto_save_state = false
		state.pal_win = pal
		mut mut_reg := &PrimitivesRegistry(reg)
		mut_reg.palette_states[wkey] = state
	}

	if win.window_info != unsafe { nil } {
		if win.theme.name != '' {
			pal.apply_theme(win.theme)
		}
		pal.set_titlebar_visible(false)
		pal.set_title_visible(false)
		pal.set_resizable(false)
		pal.set_minimizable(false)
		pal.set_maximizable(false)
		pal.set_window_level('floating')
		pal.set_vibrancy('hud')
		pal.set_corner_radius(14.0)
		pal.set_movable_by_window_background(true)
		pal.set_padding(14)
		pal.set_spacing(8)
	}

	pal.begin_row('cmd_pal_header')
	pal.add_badge('cmd_pal_badge', 'COMMAND PALETTE', 'info')
	pal.add_hotkey_badge('cmd_pal_hint_open', '⌘K', 'Open')
	pal.add_hotkey_badge('cmd_pal_hint_run', '↵', 'Execute')
	pal.add_hotkey_badge('cmd_pal_hint_esc', 'Esc', 'Dismiss')
	pal.add_button('cmd_pal_close', '✕')
	pal.end_row()

	pal.add_search_field('cmd_pal_search', 'Search commands by name, description, or shortcut...')
	pal.set_control_width('cmd_pal_search', 584)

	pal.add_table('cmd_pal_results', ['Command', 'Description', 'Shortcut'])
	pal.set_control_width('cmd_pal_results', 584)
	pal.set_control_height('cmd_pal_results', 220)
	pal.set_table_rows('cmd_pal_results', command_rows_from_entries(initial_cmds))

	pal.begin_row('cmd_pal_footer')
	first_badge := if initial_cmds.len > 0 {
		format_shortcut_badge(initial_cmds[0].shortcut)
	} else {
		'—'
	}
	first_title := if initial_cmds.len > 0 {
		initial_cmds[0].title
	} else {
		'No commands registered'
	}
	pal.add_hotkey_badge('cmd_pal_sel_shortcut', first_badge, first_title)
	pal.add_button('cmd_pal_run', 'Run Selected Command')
	pal.end_row()

	parent_ref := unsafe { &SimpleWindow(win) }

	pal.on_click('cmd_pal_close', fn (mut pw SimpleWindow) {
		pw.close()
	})
	pal.on_shortcut('escape', fn (mut pw SimpleWindow) {
		pw.close()
	})
	pal.on_change('cmd_pal_search', fn [parent_ref, mut state] (mut pw SimpleWindow, query string) {
		matches := parent_ref.filter_commands(query)
		state.filtered = matches
		state.selected_idx = 0
		pw.set_table_rows('cmd_pal_results', command_rows_from_entries(matches))
		update_command_palette_selection_ui(mut pw, state)
	})
	pal.on_enter('cmd_pal_search', fn [parent_ref, state] (mut pw SimpleWindow) {
		execute_palette_selection(parent_ref, mut pw, state)
	})
	pal.on_shortcut('enter', fn [parent_ref, state] (mut pw SimpleWindow) {
		execute_palette_selection(parent_ref, mut pw, state)
	})
	pal.on_shortcut('down', fn [mut state] (mut pw SimpleWindow) {
		if state.filtered.len > 0 {
			state.selected_idx = (state.selected_idx + 1) % state.filtered.len
			update_command_palette_selection_ui(mut pw, state)
		}
	})
	pal.on_shortcut('up', fn [mut state] (mut pw SimpleWindow) {
		if state.filtered.len > 0 {
			state.selected_idx = (state.selected_idx - 1 + state.filtered.len) % state.filtered.len
			update_command_palette_selection_ui(mut pw, state)
		}
	})
	pal.on_table_select('cmd_pal_results', fn [mut state] (mut pw SimpleWindow, val string) {
		idx := val.int()
		if idx >= 0 && idx < state.filtered.len {
			state.selected_idx = idx
			update_command_palette_selection_ui(mut pw, state)
		}
	})
	pal.on_table_double_click('cmd_pal_results', fn [parent_ref, mut state] (mut pw SimpleWindow, val string) {
		idx := val.int()
		if idx >= 0 && idx < state.filtered.len {
			state.selected_idx = idx
		}
		execute_palette_selection(parent_ref, mut pw, state)
	})
	pal.on_click('cmd_pal_run', fn [parent_ref, state] (mut pw SimpleWindow) {
		execute_palette_selection(parent_ref, mut pw, state)
	})

	if win.window_info != unsafe { nil } {
		pal.run()
		px := win.get_x()
		py := win.get_y()
		pw := win.get_width()
		if pw > 0 {
			pal.set_position(px + (pw - 620) / 2, py + 72)
		}
		if initial_cmds.len > 0 {
			pal.set_table_selected('cmd_pal_results', 0)
		}
	}
	return pal
}

// close_command_palette closes the active Command Palette window if open.
pub fn (win &SimpleWindow) close_command_palette() &SimpleWindow {
	reg := get_primitives_registry()
	wkey := primitives_win_key(win)
	if state := reg.palette_states[wkey] {
		if state != unsafe { nil } && state.pal_win != unsafe { nil }
			&& state.pal_win.window_info != unsafe { nil } {
			state.pal_win.close()
		}
	}
	return win
}

// get_command_palette_window returns the active Command Palette SimpleWindow handle, if created.
pub fn (win &SimpleWindow) get_command_palette_window() ?&SimpleWindow {
	reg := get_primitives_registry()
	wkey := primitives_win_key(win)
	if state := reg.palette_states[wkey] {
		if state != unsafe { nil } && state.pal_win != unsafe { nil } {
			return state.pal_win
		}
	}
	return none
}

// filter_command_palette updates the live Command Palette search query and returns matched commands.
pub fn (win &SimpleWindow) filter_command_palette(query string) []CommandEntry {
	reg := get_primitives_registry()
	wkey := primitives_win_key(win)
	matches := win.filter_commands(query)
	if state := reg.palette_states[wkey] {
		unsafe {
			mut ms := &CommandPaletteState(state)
			ms.filtered = matches
			ms.selected_idx = 0
			if ms.pal_win != nil {
				ms.pal_win.set_text('cmd_pal_search', query)
				ms.pal_win.set_table_rows('cmd_pal_results', command_rows_from_entries(matches))
				update_command_palette_selection_ui(mut ms.pal_win, ms)
			}
		}
	}
	return matches
}

// =============================================================================
// 3. Virtualized Data Table (100k+ Rows with Constant Memory Windowing)
// =============================================================================

// VirtualTableRowProvider supplies row cell strings lazily for a 0-based row index.
pub type VirtualTableRowProvider = fn (row_idx int) []string

// VirtualTableConfig configures a paginated virtualized data table.
pub struct VirtualTableConfig {
pub mut:
	name       string
	columns    []string
	total_rows int
	page_size  int                     = 50
	height     int                     = 260
	width      int                     = 720
	provider   VirtualTableRowProvider = unsafe { nil }
}

// VirtualTableState holds runtime pagination and windowing state for a virtual table.
@[heap]
pub struct VirtualTableState {
pub mut:
	name         string
	columns      []string
	total_rows   int
	page_size    int
	current_page int
	total_pages  int
	start_row    int
	end_row      int
	provider     VirtualTableRowProvider = unsafe { nil }
}

// compute_virtual_page_range computes (clamped_page, total_pages, start_row, end_row) for a virtual table slice.
pub fn compute_virtual_page_range(total_rows int, page_size int, page int) (int, int, int, int) {
	eff_total := if total_rows > 0 { total_rows } else { 0 }
	eff_size := if page_size > 0 { page_size } else { 50 }
	if eff_total == 0 {
		return 0, 1, 0, 0
	}
	total_pages := (eff_total + eff_size - 1) / eff_size
	mut clamped_page := page
	if clamped_page < 0 {
		clamped_page = 0
	}
	if clamped_page >= total_pages {
		clamped_page = total_pages - 1
	}
	start_row := clamped_page * eff_size
	mut end_row := start_row + eff_size
	if end_row > eff_total {
		end_row = eff_total
	}
	return clamped_page, total_pages, start_row, end_row
}

// slice_virtual_table_rows materializes only the active page slice [start_row, end_row) via provider.
pub fn slice_virtual_table_rows(total_rows int, page_size int, page int, col_count int, provider VirtualTableRowProvider) [][]string {
	if provider == unsafe { nil } || total_rows <= 0 {
		return [][]string{}
	}
	_, _, start_row, end_row := compute_virtual_page_range(total_rows, page_size, page)
	mut slice := [][]string{cap: end_row - start_row}
	for r := start_row; r < end_row; r++ {
		raw := provider(r)
		if col_count > 0 && raw.len != col_count {
			mut norm := []string{len: col_count, init: ''}
			limit := if raw.len < col_count { raw.len } else { col_count }
			for c in 0 .. limit {
				norm[c] = raw[c]
			}
			slice << norm
		} else {
			slice << raw
		}
	}
	return slice
}

fn (win &SimpleWindow) render_virtual_table_page(name string, mut st VirtualTableState, page int) {
	clamped_page, total_pages, start_row, end_row := compute_virtual_page_range(st.total_rows,
		st.page_size, page)
	st.current_page = clamped_page
	st.total_pages = total_pages
	st.start_row = start_row
	st.end_row = end_row

	rows := slice_virtual_table_rows(st.total_rows, st.page_size, clamped_page, st.columns.len,
		st.provider)
	win.set_table_rows(name, rows)

	info_text := if st.total_rows == 0 {
		'Rows 0 of 0 (Page 1 / 1)'
	} else {
		'Rows ${format_thousands(start_row + 1)}-${format_thousands(end_row)} of ${format_thousands(st.total_rows)}  |  Page ${format_thousands(clamped_page + 1)} / ${format_thousands(total_pages)}'
	}
	info_lbl := '${name}_info'
	if win.has_control(info_lbl) {
		win.set_text(info_lbl, info_text)
	}
}

// add_virtual_table adds a virtualized table control backed by a lazy row provider with constant-memory pagination.
pub fn (win &SimpleWindow) add_virtual_table(name string, columns []string, total_rows int, page_size int, provider VirtualTableRowProvider) &SimpleWindow {
	return win.add_virtual_table_with_config(VirtualTableConfig{
		name:       name
		columns:    columns
		total_rows: total_rows
		page_size:  page_size
		provider:   provider
	})
}

// add_virtual_table_with_config adds a virtualized data table using a VirtualTableConfig struct.
pub fn (win &SimpleWindow) add_virtual_table_with_config(cfg VirtualTableConfig) &SimpleWindow {
	real_name := if cfg.name.trim_space() != '' {
		cfg.name.trim_space()
	} else {
		win.auto_name('virtual_table')
	}
	eff_size := if cfg.page_size > 0 { cfg.page_size } else { 50 }
	eff_h := if cfg.height > 0 { cfg.height } else { 260 }
	eff_w := if cfg.width > 0 { cfg.width } else { 720 }

	win.add_table(real_name, cfg.columns)
	win.set_control_width(real_name, eff_w)
	win.set_control_height(real_name, eff_h)

	win.add_label('${real_name}_info', '')
	win.begin_row('${real_name}_pager_row')
	win.add_button('${real_name}_first', '|< First')
	win.add_button('${real_name}_prev', '< Prev')
	win.add_input('${real_name}_jump_input', '')
	win.set_placeholder('${real_name}_jump_input', 'Row #')
	win.set_control_width('${real_name}_jump_input', 95)
	win.add_button('${real_name}_jump_btn', 'Jump')
	win.add_button('${real_name}_next', 'Next >')
	win.add_button('${real_name}_last', 'Last >|')
	win.end_row()

	mut st := &VirtualTableState{
		name:       real_name
		columns:    cfg.columns.clone()
		total_rows: if cfg.total_rows > 0 { cfg.total_rows } else { 0 }
		page_size:  eff_size
		provider:   cfg.provider
	}
	reg := get_primitives_registry()
	vkey := '${primitives_win_key(win)}:${real_name}'
	unsafe {
		mut mut_reg := &PrimitivesRegistry(reg)
		mut_reg.virtual_tables[vkey] = st
	}

	win.render_virtual_table_page(real_name, mut st, 0)

	win.on_click('${real_name}_first', fn [real_name] (mut w SimpleWindow) {
		w.virtual_table_set_page(real_name, 0)
	})
	win.on_click('${real_name}_prev', fn [real_name] (mut w SimpleWindow) {
		w.virtual_table_prev_page(real_name)
	})
	win.on_click('${real_name}_next', fn [real_name] (mut w SimpleWindow) {
		w.virtual_table_next_page(real_name)
	})
	win.on_click('${real_name}_last', fn [real_name] (mut w SimpleWindow) {
		if vst := w.virtual_table_get_state(real_name) {
			w.virtual_table_set_page(real_name, vst.total_pages - 1)
		}
	})
	win.on_click('${real_name}_jump_btn', fn [real_name] (mut w SimpleWindow) {
		raw := w.get_text('${real_name}_jump_input').trim_space().replace(',', '')
		if raw != '' {
			target_one_based := raw.int()
			if target_one_based >= 1 {
				w.virtual_table_jump_to_row(real_name, target_one_based - 1)
			} else {
				w.virtual_table_jump_to_row(real_name, 0)
			}
		}
	})
	win.on_enter('${real_name}_jump_input', fn [real_name] (mut w SimpleWindow) {
		raw := w.get_text('${real_name}_jump_input').trim_space().replace(',', '')
		if raw != '' {
			target_one_based := raw.int()
			if target_one_based >= 1 {
				w.virtual_table_jump_to_row(real_name, target_one_based - 1)
			} else {
				w.virtual_table_jump_to_row(real_name, 0)
			}
		}
	})

	return win
}

// virtual_table_set_page switches a virtual table to the given 0-based page index and renders only that slice.
pub fn (win &SimpleWindow) virtual_table_set_page(name string, page int) &SimpleWindow {
	reg := get_primitives_registry()
	vkey := '${primitives_win_key(win)}:${name}'
	if st := reg.virtual_tables[vkey] {
		unsafe {
			mut mst := &VirtualTableState(st)
			win.render_virtual_table_page(name, mut mst, page)
		}
	}
	return win
}

// virtual_table_next_page advances a virtual table by one page.
pub fn (win &SimpleWindow) virtual_table_next_page(name string) &SimpleWindow {
	if st := win.virtual_table_get_state(name) {
		return win.virtual_table_set_page(name, st.current_page + 1)
	}
	return win
}

// virtual_table_prev_page moves a virtual table back by one page.
pub fn (win &SimpleWindow) virtual_table_prev_page(name string) &SimpleWindow {
	if st := win.virtual_table_get_state(name) {
		return win.virtual_table_set_page(name, st.current_page - 1)
	}
	return win
}

// virtual_table_jump_to_row jumps directly to the page containing 0-based row_idx and highlights that row.
pub fn (win &SimpleWindow) virtual_table_jump_to_row(name string, row_idx int) &SimpleWindow {
	if st := win.virtual_table_get_state(name) {
		if st.total_rows <= 0 {
			return win
		}
		mut clamped := row_idx
		if clamped < 0 {
			clamped = 0
		}
		if clamped >= st.total_rows {
			clamped = st.total_rows - 1
		}
		target_page := clamped / st.page_size
		win.virtual_table_set_page(name, target_page)
		local_idx := clamped - target_page * st.page_size
		win.set_table_selected(name, local_idx)
	}
	return win
}

// virtual_table_refresh re-queries the active page slice from the row provider.
pub fn (win &SimpleWindow) virtual_table_refresh(name string) &SimpleWindow {
	if st := win.virtual_table_get_state(name) {
		return win.virtual_table_set_page(name, st.current_page)
	}
	return win
}

// virtual_table_get_state returns a snapshot of the virtual table's pagination and windowing state.
pub fn (win &SimpleWindow) virtual_table_get_state(name string) ?VirtualTableState {
	reg := get_primitives_registry()
	vkey := '${primitives_win_key(win)}:${name}'
	if st := reg.virtual_tables[vkey] {
		return *st
	}
	return none
}

// =============================================================================
// 4. Dockable IDE Workspace (with state_store Persistence)
// =============================================================================

// DockWorkspaceConfig configures a 4-pane dockable IDE workspace (left, center, right, bottom).
pub struct DockWorkspaceConfig {
pub mut:
	left_title     string            = 'Explorer'
	center_title   string            = 'Workspace'
	right_title    string            = 'Inspector'
	bottom_title   string            = 'Console'
	show_left      bool              = true
	show_center    bool              = true
	show_right     bool              = true
	show_bottom    bool              = true
	height         int               = 380
	bottom_height  int               = 130
	left_ratio     f64               = 0.22
	right_ratio    f64               = 0.72
	left_builder   VoidEventCallback = unsafe { nil }
	center_builder VoidEventCallback = unsafe { nil }
	right_builder  VoidEventCallback = unsafe { nil }
	bottom_builder VoidEventCallback = unsafe { nil }
}

struct DockLayoutPersisted {
mut:
	left_title   string
	center_title string
	right_title  string
	bottom_title string
	show_left    bool
	show_center  bool
	show_right   bool
	show_bottom  bool
}

@[heap]
struct DockWorkspaceState {
mut:
	name string
	cfg  DockWorkspaceConfig
}

fn dock_state_store_key(name string) string {
	return 'dock_layout_${name}'
}

fn normalize_dock_pane_name(pane string) string {
	return pane.trim_space().to_lower()
}

fn (win &SimpleWindow) apply_dock_pane_visibility(name string, pane string, visible bool) {
	if pane == 'bottom' {
		win.set_control_visible('${name}_bottom', visible)
		return
	}
	body_name := '${name}_${pane}_body'
	if win.has_control(body_name) {
		win.set_control_visible(body_name, visible)
	}
	pane_name := '${name}_${pane}'
	idx := win.find_control(pane_name)
	if idx >= 0 {
		unsafe {
			mut w := &SimpleWindow(win)
			mut entry := w.controls[idx]
			entry.visible = visible
			w.controls[idx] = entry
		}
	}
}

fn (win &SimpleWindow) apply_dock_visibility(name string, cfg DockWorkspaceConfig) {
	win.apply_dock_pane_visibility(name, 'left', cfg.show_left)
	win.apply_dock_pane_visibility(name, 'center', cfg.show_center)
	win.apply_dock_pane_visibility(name, 'right', cfg.show_right)
	win.apply_dock_pane_visibility(name, 'bottom', cfg.show_bottom)
}

// create_dock_workspace creates a 4-pane dockable IDE workspace (left, center, right, bottom)
// with toggleable panes and state_store layout persistence.
pub fn (win &SimpleWindow) create_dock_workspace(name string, cfg DockWorkspaceConfig) &SimpleWindow {
	real_name := if name.trim_space() != '' {
		name.trim_space()
	} else {
		win.auto_name('dock_workspace')
	}
	mut eff_cfg := cfg
	if eff_cfg.left_title == '' {
		eff_cfg.left_title = 'Explorer'
	}
	if eff_cfg.center_title == '' {
		eff_cfg.center_title = 'Workspace'
	}
	if eff_cfg.right_title == '' {
		eff_cfg.right_title = 'Inspector'
	}
	if eff_cfg.bottom_title == '' {
		eff_cfg.bottom_title = 'Console'
	}
	if eff_cfg.height <= 0 {
		eff_cfg.height = 380
	}
	if eff_cfg.bottom_height <= 0 {
		eff_cfg.bottom_height = 130
	}

	// Top horizontal 3-pane dock row (Left | Center | Right) aligned cleanly at top
	win.begin_flex_box('${real_name}_top_row', 'row', 'start', 'top')

	// Left Pane
	win.begin_group_box('${real_name}_left', eff_cfg.left_title)
	win.begin_flex_box('${real_name}_left_body', 'column', 'start', 'stretch')
	if eff_cfg.left_builder != unsafe { nil } {
		unsafe {
			mut mw := &SimpleWindow(win)
			eff_cfg.left_builder(mut mw)
		}
	} else {
		win.add_label('${real_name}_left_placeholder', '${eff_cfg.left_title} Pane')
	}
	win.end_flex_box()
	win.end_group_box()

	// Center Pane
	win.begin_group_box('${real_name}_center', eff_cfg.center_title)
	win.begin_flex_box('${real_name}_center_body', 'column', 'start', 'stretch')
	if eff_cfg.center_builder != unsafe { nil } {
		unsafe {
			mut mw := &SimpleWindow(win)
			eff_cfg.center_builder(mut mw)
		}
	} else {
		win.add_label('${real_name}_center_placeholder', '${eff_cfg.center_title} Pane')
	}
	win.end_flex_box()
	win.end_group_box()

	// Right Pane
	win.begin_group_box('${real_name}_right', eff_cfg.right_title)
	win.begin_flex_box('${real_name}_right_body', 'column', 'start', 'stretch')
	if eff_cfg.right_builder != unsafe { nil } {
		unsafe {
			mut mw := &SimpleWindow(win)
			eff_cfg.right_builder(mut mw)
		}
	} else {
		win.add_label('${real_name}_right_placeholder', '${eff_cfg.right_title} Pane')
	}
	win.end_flex_box()
	win.end_group_box()

	win.end_flex_box()

	// Register body control markers for safe per-pane visibility toggling
	unsafe {
		mut w := &SimpleWindow(win)
		w.upsert_control('${real_name}_left_body', 'container', '', '', false, 0)
		w.upsert_control('${real_name}_center_body', 'container', '', '', false, 0)
		w.upsert_control('${real_name}_right_body', 'container', '', '', false, 0)
	}

	// Bottom Pane directly in main vertical stack so hiding collapses it cleanly
	win.begin_group_box('${real_name}_bottom', eff_cfg.bottom_title)
	if eff_cfg.bottom_builder != unsafe { nil } {
		unsafe {
			mut mw := &SimpleWindow(win)
			eff_cfg.bottom_builder(mut mw)
		}
	} else {
		win.add_label('${real_name}_bottom_placeholder', '${eff_cfg.bottom_title} Pane')
	}
	win.end_group_box()

	reg := get_primitives_registry()
	dkey := '${primitives_win_key(win)}:${real_name}'
	unsafe {
		mut mut_reg := &PrimitivesRegistry(reg)
		mut_reg.dock_spaces[dkey] = &DockWorkspaceState{
			name: real_name
			cfg:  eff_cfg
		}
	}

	win.apply_dock_visibility(real_name, eff_cfg)
	return win
}

// toggle_dock_pane toggles visibility of one pane ('left', 'center', 'right', or 'bottom') in a dock workspace.
pub fn (win &SimpleWindow) toggle_dock_pane(name string, pane string) &SimpleWindow {
	reg := get_primitives_registry()
	dkey := '${primitives_win_key(win)}:${name.trim_space()}'
	if st := reg.dock_spaces[dkey] {
		p := normalize_dock_pane_name(pane)
		unsafe {
			mut mst := &DockWorkspaceState(st)
			match p {
				'left' {
					mst.cfg.show_left = !mst.cfg.show_left
					win.apply_dock_pane_visibility(mst.name, 'left', mst.cfg.show_left)
				}
				'center' {
					mst.cfg.show_center = !mst.cfg.show_center
					win.apply_dock_pane_visibility(mst.name, 'center', mst.cfg.show_center)
				}
				'right' {
					mst.cfg.show_right = !mst.cfg.show_right
					win.apply_dock_pane_visibility(mst.name, 'right', mst.cfg.show_right)
				}
				'bottom' {
					mst.cfg.show_bottom = !mst.cfg.show_bottom
					win.apply_dock_pane_visibility(mst.name, 'bottom', mst.cfg.show_bottom)
				}
				else {}
			}
		}
	}
	return win
}

// set_dock_pane_visible explicitly sets the visibility of a named dock pane.
pub fn (win &SimpleWindow) set_dock_pane_visible(name string, pane string, visible bool) &SimpleWindow {
	reg := get_primitives_registry()
	dkey := '${primitives_win_key(win)}:${name.trim_space()}'
	if st := reg.dock_spaces[dkey] {
		p := normalize_dock_pane_name(pane)
		unsafe {
			mut mst := &DockWorkspaceState(st)
			match p {
				'left' {
					mst.cfg.show_left = visible
					win.apply_dock_pane_visibility(mst.name, 'left', visible)
				}
				'center' {
					mst.cfg.show_center = visible
					win.apply_dock_pane_visibility(mst.name, 'center', visible)
				}
				'right' {
					mst.cfg.show_right = visible
					win.apply_dock_pane_visibility(mst.name, 'right', visible)
				}
				'bottom' {
					mst.cfg.show_bottom = visible
					win.apply_dock_pane_visibility(mst.name, 'bottom', visible)
				}
				else {}
			}
		}
	}
	return win
}

// is_dock_pane_visible reports whether the specified dock pane ('left', 'center', 'right', 'bottom') is visible.
pub fn (win &SimpleWindow) is_dock_pane_visible(name string, pane string) bool {
	reg := get_primitives_registry()
	dkey := '${primitives_win_key(win)}:${name.trim_space()}'
	if st := reg.dock_spaces[dkey] {
		return match normalize_dock_pane_name(pane) {
			'left' { st.cfg.show_left }
			'center' { st.cfg.show_center }
			'right' { st.cfg.show_right }
			'bottom' { st.cfg.show_bottom }
			else { false }
		}
	}
	return false
}

// get_dock_layout returns a copy of the active DockWorkspaceConfig for the named workspace.
pub fn (win &SimpleWindow) get_dock_layout(name string) ?DockWorkspaceConfig {
	reg := get_primitives_registry()
	dkey := '${primitives_win_key(win)}:${name.trim_space()}'
	if st := reg.dock_spaces[dkey] {
		return st.cfg
	}
	return none
}

// save_dock_layout persists the dock workspace pane visibility and titles into win.state_store.
pub fn (win &SimpleWindow) save_dock_layout(name string) &SimpleWindow {
	real_name := name.trim_space()
	reg := get_primitives_registry()
	dkey := '${primitives_win_key(win)}:${real_name}'
	if st := reg.dock_spaces[dkey] {
		payload := DockLayoutPersisted{
			left_title:   st.cfg.left_title
			center_title: st.cfg.center_title
			right_title:  st.cfg.right_title
			bottom_title: st.cfg.bottom_title
			show_left:    st.cfg.show_left
			show_center:  st.cfg.show_center
			show_right:   st.cfg.show_right
			show_bottom:  st.cfg.show_bottom
		}
		win.set_state(dock_state_store_key(real_name), json2.encode(payload))
		win.set_state_bool('dock.${real_name}.left', st.cfg.show_left)
		win.set_state_bool('dock.${real_name}.center', st.cfg.show_center)
		win.set_state_bool('dock.${real_name}.right', st.cfg.show_right)
		win.set_state_bool('dock.${real_name}.bottom', st.cfg.show_bottom)
	}
	return win
}

// restore_dock_layout restores the dock workspace pane visibility and titles from win.state_store.
pub fn (win &SimpleWindow) restore_dock_layout(name string) &SimpleWindow {
	real_name := name.trim_space()
	reg := get_primitives_registry()
	dkey := '${primitives_win_key(win)}:${real_name}'
	if st := reg.dock_spaces[dkey] {
		raw := win.get_state(dock_state_store_key(real_name))
		unsafe {
			mut mst := &DockWorkspaceState(st)
			if raw.trim_space() != '' {
				decoded := json2.decode[DockLayoutPersisted](raw) or {
					DockLayoutPersisted{
						left_title:   mst.cfg.left_title
						center_title: mst.cfg.center_title
						right_title:  mst.cfg.right_title
						bottom_title: mst.cfg.bottom_title
						show_left:    win.get_state_bool_or('dock.${real_name}.left', mst.cfg.show_left)
						show_center:  win.get_state_bool_or('dock.${real_name}.center', mst.cfg.show_center)
						show_right:   win.get_state_bool_or('dock.${real_name}.right', mst.cfg.show_right)
						show_bottom:  win.get_state_bool_or('dock.${real_name}.bottom', mst.cfg.show_bottom)
					}
				}
				mst.cfg.show_left = decoded.show_left
				mst.cfg.show_center = decoded.show_center
				mst.cfg.show_right = decoded.show_right
				mst.cfg.show_bottom = decoded.show_bottom
				if decoded.left_title != '' {
					mst.cfg.left_title = decoded.left_title
				}
				if decoded.center_title != '' {
					mst.cfg.center_title = decoded.center_title
				}
				if decoded.right_title != '' {
					mst.cfg.right_title = decoded.right_title
				}
				if decoded.bottom_title != '' {
					mst.cfg.bottom_title = decoded.bottom_title
				}
			} else if win.has_state('dock.${real_name}.left')
				|| win.has_state('dock.${real_name}.right')
				|| win.has_state('dock.${real_name}.bottom') {
				mst.cfg.show_left = win.get_state_bool_or('dock.${real_name}.left', mst.cfg.show_left)
				mst.cfg.show_center = win.get_state_bool_or('dock.${real_name}.center', mst.cfg.show_center)
				mst.cfg.show_right = win.get_state_bool_or('dock.${real_name}.right', mst.cfg.show_right)
				mst.cfg.show_bottom = win.get_state_bool_or('dock.${real_name}.bottom', mst.cfg.show_bottom)
			}
			win.apply_dock_visibility(real_name, mst.cfg)
		}
	}
	return win
}

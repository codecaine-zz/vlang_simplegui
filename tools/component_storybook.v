module main

import os
import simplegui

struct CatalogItem {
pub:
	id             string
	ctrl_name      string
	category       string
	title          string
	api_name       string
	description    string
	default_text   string
	default_width  int
	supports_text  bool
	supports_width bool
	snippet_tpl    string
}

struct ControlProps {
pub mut:
	text       string
	width      int
	enabled    bool = true
	visible    bool = true
	error_text string
}

struct StorybookState {
pub mut:
	catalog         []CatalogItem
	filtered        []CatalogItem
	selected_id     string = 'input'
	category_filter string = 'All Categories'
	search_query    string
	theme_name      string = 'Tokyo Night'
	props           map[string]ControlProps
	event_seq       int
	syncing_ui      bool
	ready           bool
}

fn storybook_categories() []string {
	return [
		'Standard Inputs',
		'Buttons & Toggles',
		'Pickers & Sliders',
		'Data & Grids',
		'Charts & Telemetry',
		'Layout & Navigation',
		'God-Mode & VFX',
	]
}

fn storybook_catalog() []CatalogItem {
	return [
		// 1. Standard Inputs
		CatalogItem{
			id:             'input'
			ctrl_name:      'pv_input'
			category:       'Standard Inputs'
			title:          'Text Input'
			api_name:       'add_input'
			description:    'Native NSTextField single-line editable text field.'
			default_text:   'Ada Lovelace'
			default_width:  340
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_input('my_input', '{{TEXT}}')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'password'
			ctrl_name:      'pv_password'
			category:       'Standard Inputs'
			title:          'Password Field'
			api_name:       'add_password'
			description:    'Native NSSecureTextField masked credential input.'
			default_text:   'demo-pass-2026'
			default_width:  340
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_password('my_password', '{{TEXT}}')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'search'
			ctrl_name:      'pv_search'
			category:       'Standard Inputs'
			title:          'Search Field'
			api_name:       'add_search_field'
			description:    'Native NSSearchField with clear button and live change events.'
			default_text:   'Filter components...'
			default_width:  340
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_search_field('my_search', '{{TEXT}}')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'textarea'
			ctrl_name:      'pv_textarea'
			category:       'Standard Inputs'
			title:          'Multi-Line Textarea'
			api_name:       'add_textarea'
			description:    'Scrollable NSTextView multi-line rich text editor.'
			default_text:   'Native NSTextView editor.\nSupports multi-line editing and live styling.'
			default_width:  420
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_textarea('my_notes', '{{TEXT}}')\n\t.width({{WIDTH}})\n\t.height(90)"
		},
		CatalogItem{
			id:             'token_field'
			ctrl_name:      'pv_token_field'
			category:       'Standard Inputs'
			title:          'Token Field'
			api_name:       'add_token_field'
			description:    'Native NSTokenField pill tag input.'
			default_text:   'vlang,macos,appkit,metal'
			default_width:  380
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_token_field('my_tokens', '{{TEXT}}')\n\t.width({{WIDTH}})"
		},
		// 2. Buttons & Toggles
		CatalogItem{
			id:             'button'
			ctrl_name:      'pv_button'
			category:       'Buttons & Toggles'
			title:          'Push Button'
			api_name:       'add_button'
			description:    'Standard native NSButton push trigger.'
			default_text:   'Deploy Release'
			default_width:  240
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_button('btn_deploy', '{{TEXT}}')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'badge_button'
			ctrl_name:      'pv_badge_button'
			category:       'Buttons & Toggles'
			title:          'Badge Button'
			api_name:       'add_badge_button'
			description:    'Push button paired with an inline numeric alert pill.'
			default_text:   'Build Alerts'
			default_width:  240
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_badge_button('btn_alerts', '{{TEXT}}', 4, '#ef4444')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'checkbox'
			ctrl_name:      'pv_checkbox'
			category:       'Buttons & Toggles'
			title:          'Checkbox'
			api_name:       'add_checkbox'
			description:    'Native NSButton checkmark toggle control.'
			default_text:   'Enable Hardware Acceleration'
			default_width:  280
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_checkbox('chk_hw', '{{TEXT}}', true)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'switch'
			ctrl_name:      'pv_switch'
			category:       'Buttons & Toggles'
			title:          'Native Switch'
			api_name:       'add_switch'
			description:    'Native macOS NSSwitch binary toggle with label.'
			default_text:   'Live Hot Reload'
			default_width:  260
			supports_text:  false
			supports_width: false
			snippet_tpl:    "win.add_switch('sw_reload', '{{TEXT}}', true)"
		},
		CatalogItem{
			id:             'radio_group'
			ctrl_name:      'pv_radio_group'
			category:       'Buttons & Toggles'
			title:          'Radio Group'
			api_name:       'add_radio_group'
			description:    'Mutually exclusive vertical radio option stack.'
			default_text:   'ARM64 Native'
			default_width:  260
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_radio_group('rad_arch', ['ARM64 Native', 'Universal Binary', 'Debug Build'], 'ARM64 Native')\n\t.width({{WIDTH}})"
		},
		// 3. Pickers & Sliders
		CatalogItem{
			id:             'dropdown'
			ctrl_name:      'pv_dropdown'
			category:       'Pickers & Sliders'
			title:          'Dropdown Menu'
			api_name:       'add_dropdown'
			description:    'Native NSPopUpButton selection menu.'
			default_text:   'Production'
			default_width:  260
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_dropdown('dd_env', ['Production', 'Staging', 'Preview', 'Local'], 'Production')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'segmented'
			ctrl_name:      'pv_segmented'
			category:       'Pickers & Sliders'
			title:          'Segmented Control'
			api_name:       'add_segmented_control'
			description:    'Native NSSegmentedControl multi-option pill bar.'
			default_text:   'Overview'
			default_width:  360
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_segmented_control('seg_view', ['Overview', 'Inspector', 'Console', 'Export'], 'Overview')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'slider'
			ctrl_name:      'pv_slider'
			category:       'Pickers & Sliders'
			title:          'Horizontal Slider'
			api_name:       'add_slider'
			description:    'Native NSSlider continuous numeric value slider.'
			default_text:   '68'
			default_width:  320
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_slider('sld_gain', 68)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'knob'
			ctrl_name:      'pv_knob'
			category:       'Pickers & Sliders'
			title:          'Rotary Knob'
			api_name:       'add_knob'
			description:    'Interactive 270-degree vector rotary dial.'
			default_text:   '72'
			default_width:  160
			supports_text:  false
			supports_width: false
			snippet_tpl:    "win.add_knob('knb_drive', 72)"
		},
		CatalogItem{
			id:             'date_picker'
			ctrl_name:      'pv_date_picker'
			category:       'Pickers & Sliders'
			title:          'Date Picker'
			api_name:       'add_date_picker'
			description:    'Native NSDatePicker date entry control.'
			default_text:   '2026-10-20'
			default_width:  220
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_date_picker('dt_release', '{{TEXT}}')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'color_well'
			ctrl_name:      'pv_color_well'
			category:       'Pickers & Sliders'
			title:          'Color Well'
			api_name:       'add_color_well'
			description:    'Native NSColorWell swatch opening NSColorPanel.'
			default_text:   '#38bdf8'
			default_width:  140
			supports_text:  true
			supports_width: false
			snippet_tpl:    "win.add_color_well('col_accent', '{{TEXT}}')"
		},
		CatalogItem{
			id:             'rating'
			ctrl_name:      'pv_rating'
			category:       'Pickers & Sliders'
			title:          'Star Rating'
			api_name:       'add_rating'
			description:    'Native NSLevelIndicator 5-star interactive rating control.'
			default_text:   '4'
			default_width:  200
			supports_text:  false
			supports_width: false
			snippet_tpl:    "win.add_rating('rt_score', 4)"
		},
		// 4. Data & Grids
		CatalogItem{
			id:             'list_box'
			ctrl_name:      'pv_list_box'
			category:       'Data & Grids'
			title:          'List Box'
			api_name:       'add_list_box'
			description:    'Scrollable NSTableView list selection control.'
			default_text:   'Core Engine'
			default_width:  360
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_list_box('lst_modules', ['Core Engine', 'Theme Presets', 'Event Bus', 'Layout Engine'])\n\t.width({{WIDTH}})\n\t.height(110)"
		},
		CatalogItem{
			id:             'table'
			ctrl_name:      'pv_table'
			category:       'Data & Grids'
			title:          'Data Table'
			api_name:       'add_table'
			description:    'Multi-column NSTableView with headers and structured rows.'
			default_text:   'Window'
			default_width:  460
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_table('tbl_status', ['Module', 'Framework', 'Status'])\n\t.width({{WIDTH}})\n\t.height(120)"
		},
		CatalogItem{
			id:             'property_grid'
			ctrl_name:      'pv_property_grid'
			category:       'Data & Grids'
			title:          'Property Grid'
			api_name:       'add_property_grid'
			description:    'Structured key-value inspector grid.'
			default_text:   'Metal 3'
			default_width:  380
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_property_grid('pg_env', {'Renderer': 'Metal 3', 'Target': 'macOS 14+', 'FPS': '120 Hz'})\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'stat_card'
			ctrl_name:      'pv_stat_card'
			category:       'Data & Grids'
			title:          'KPI Stat Card'
			api_name:       'add_stat_card'
			description:    'Elevated metric card with primary value and semantic trend.'
			default_text:   '120 FPS'
			default_width:  280
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_stat_card('kpi_fps', 'Frame Pacing', '{{TEXT}}', '+14% vs target', 'success')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'badge'
			ctrl_name:      'pv_badge'
			category:       'Data & Grids'
			title:          'Semantic Badge'
			api_name:       'add_badge'
			description:    'Rounded semantic pill badge for status tagging.'
			default_text:   'NATIVE READY'
			default_width:  180
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_badge('bdg_ready', '{{TEXT}}', 'success')\n\t.width({{WIDTH}})"
		},
		// 5. Charts & Telemetry
		CatalogItem{
			id:             'chart'
			ctrl_name:      'pv_chart'
			category:       'Charts & Telemetry'
			title:          'Area Chart'
			api_name:       'add_chart'
			description:    'CoreGraphics smooth area & line telemetry chart.'
			default_text:   'area'
			default_width:  460
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_chart('cht_perf', 'area', 130)\n\t.width({{WIDTH}})\nwin.set_chart_data('cht_perf', [24.0, 38.0, 34.0, 56.0, 52.0, 74.0, 88.0, 94.0])"
		},
		CatalogItem{
			id:             'sparkline'
			ctrl_name:      'pv_sparkline'
			category:       'Charts & Telemetry'
			title:          'Sparkline'
			api_name:       'add_sparkline'
			description:    'Compact inline trend sparkline chart.'
			default_text:   'sparkline'
			default_width:  380
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_sparkline('spk_cpu', [18.0, 26.0, 22.0, 41.0, 37.0, 55.0, 68.0, 79.0], 70)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'radial_gauge'
			ctrl_name:      'pv_radial_gauge'
			category:       'Charts & Telemetry'
			title:          'Radial Gauge'
			api_name:       'add_radial_gauge'
			description:    'Vector dial gauge with threshold arc and readout.'
			default_text:   '78.5'
			default_width:  240
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_radial_gauge('gg_gpu', 'GPU Load', 78.5, 0.0, 100.0, '%')\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'progress'
			ctrl_name:      'pv_progress'
			category:       'Charts & Telemetry'
			title:          'Progress Bar'
			api_name:       'add_progress_indicator'
			description:    'Native NSProgressIndicator determinate progress bar.'
			default_text:   '74'
			default_width:  400
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_progress_indicator('prg_build', 74)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'activity_rings'
			ctrl_name:      'pv_activity_rings'
			category:       'Charts & Telemetry'
			title:          'Activity Rings'
			api_name:       'add_activity_rings'
			description:    'Concentric multi-metric activity ring visualizer.'
			default_text:   '88, 74, 96'
			default_width:  160
			supports_text:  false
			supports_width: false
			snippet_tpl:    "win.add_activity_rings('rings_sys', [88.0, 74.0, 96.0], ['#f43f5e', '#10b981', '#38bdf8'], 110)"
		},
		// 6. Layout & Navigation
		CatalogItem{
			id:             'tabs'
			ctrl_name:      'pv_tabs'
			category:       'Layout & Navigation'
			title:          'Tab Bar'
			api_name:       'add_tabs'
			description:    'Interactive tab strip for multi-pane workspace navigation.'
			default_text:   'General'
			default_width:  420
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_tabs('tab_nav', ['General', 'Appearance', 'Bindings', 'Preview'])\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'breadcrumbs'
			ctrl_name:      'pv_breadcrumbs'
			category:       'Layout & Navigation'
			title:          'Breadcrumbs'
			api_name:       'add_breadcrumbs'
			description:    'Clickable hierarchical breadcrumb path trail.'
			default_text:   'Primary'
			default_width:  420
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_breadcrumbs('bc_path', ['Workspace', 'Components', 'Buttons', 'Primary'])\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'pagination'
			ctrl_name:      'pv_pagination'
			category:       'Layout & Navigation'
			title:          'Pagination'
			api_name:       'add_pagination'
			description:    'Compact page selector bar with previous/next controls.'
			default_text:   '2'
			default_width:  360
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_pagination('pg_list', 8, 2)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'wizard_stepper'
			ctrl_name:      'pv_wizard_stepper'
			category:       'Layout & Navigation'
			title:          'Wizard Stepper'
			api_name:       'add_wizard_stepper'
			description:    'Multi-step progress header for guided workflows.'
			default_text:   'Configure'
			default_width:  480
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_wizard_stepper('stp_flow', ['Select', 'Configure', 'Preview', 'Export'], 2)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'banner'
			ctrl_name:      'pv_banner'
			category:       'Layout & Navigation'
			title:          'Alert Banner'
			api_name:       'add_banner'
			description:    'Inline semantic notification banner.'
			default_text:   'All native AppKit controls initialized at 120Hz.'
			default_width:  480
			supports_text:  true
			supports_width: true
			snippet_tpl:    "win.add_banner('bnr_info', '{{TEXT}}', 'info')\n\t.width({{WIDTH}})"
		},
		// 7. God-Mode & VFX
		CatalogItem{
			id:             'shader_canvas'
			ctrl_name:      'pv_shader_canvas'
			category:       'God-Mode & VFX'
			title:          '4D Shader Canvas'
			api_name:       'add_shader_canvas'
			description:    'Interactive real-time procedural 4D ray-marched shader.'
			default_text:   'tesseract_4d'
			default_width:  420
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_shader_canvas('vfx_tesseract', 'tesseract_4d', 140)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'particle_emitter'
			ctrl_name:      'pv_particle_emitter'
			category:       'God-Mode & VFX'
			title:          'Particle Emitter'
			api_name:       'add_particle_emitter'
			description:    'Interactive physics particle burst simulation field.'
			default_text:   'supernova_burst'
			default_width:  420
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_particle_emitter('vfx_particles', 'supernova_burst', 48, 140)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'hologram_card'
			ctrl_name:      'pv_hologram_card'
			category:       'God-Mode & VFX'
			title:          'Hologram Card'
			api_name:       'add_hologram_card'
			description:    'Iridescent foil telemetry card with live sheen.'
			default_text:   '120 FPS'
			default_width:  360
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_hologram_card('vfx_holo', 'QUANTUM CORE', 'Ray-Marched Shader', '120 FPS', 'EDR', 'iridescent_foil', 120)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'nixie_display'
			ctrl_name:      'pv_nixie_display'
			category:       'God-Mode & VFX'
			title:          'Nixie Display'
			api_name:       'add_nixie_display'
			description:    'Warm glowing vacuum-tube numeric instrumentation readout.'
			default_text:   '084.20 Hz'
			default_width:  360
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_nixie_display('vfx_nixie', 'SYSTEM CLOCK', '{{TEXT}}', 'amber_tube', 86)\n\t.width({{WIDTH}})"
		},
		CatalogItem{
			id:             'polar_radar'
			ctrl_name:      'pv_polar_radar'
			category:       'God-Mode & VFX'
			title:          'Polar Radar Sonar'
			api_name:       'add_polar_radar_sonar'
			description:    '360-degree animated sweep radar scope with targets.'
			default_text:   'LIDAR SWEEP'
			default_width:  240
			supports_text:  false
			supports_width: true
			snippet_tpl:    "win.add_polar_radar_sonar('vfx_radar', 'LIDAR SWEEP', 1.2, 5, 140)\n\t.width({{WIDTH}})"
		},
	]
}

fn format_catalog_label(item CatalogItem) string {
	return '[${item.category}] ${item.title}'
}

fn filter_catalog(items []CatalogItem, category string, query string) []CatalogItem {
	cat_norm := category.trim_space()
	q_norm := query.trim_space().to_lower()
	mut out := []CatalogItem{}
	for item in items {
		if cat_norm != '' && cat_norm != 'All Categories' && item.category != cat_norm {
			continue
		}
		if q_norm != '' {
			matches := item.title.to_lower().contains(q_norm)
				|| item.category.to_lower().contains(q_norm)
				|| item.api_name.to_lower().contains(q_norm)
				|| item.description.to_lower().contains(q_norm)
				|| item.id.to_lower().contains(q_norm)
			if !matches {
				continue
			}
		}
		out << item
	}
	return out
}

fn find_catalog_item(items []CatalogItem, id string) ?CatalogItem {
	for item in items {
		if item.id == id {
			return item
		}
	}
	return none
}

fn resolve_theme_selection(themes []string, raw_val string) string {
	trimmed := raw_val.trim_space()
	if trimmed == '' {
		return ''
	}
	if trimmed.bytes().all(it >= `0` && it <= `9`) {
		idx := trimmed.int()
		if idx >= 0 && idx < themes.len {
			return themes[idx]
		}
	}
	for t in themes {
		if t.to_lower() == trimmed.to_lower() {
			return t
		}
	}
	return simplegui.get_theme(trimmed).name
}

fn resolve_category_selection(categories []string, raw_val string) string {
	trimmed := raw_val.trim_space()
	if trimmed == '' {
		return 'All Categories'
	}
	if trimmed.bytes().all(it >= `0` && it <= `9`) {
		idx := trimmed.int()
		if idx >= 0 && idx < categories.len {
			return categories[idx]
		}
	}
	return trimmed
}

fn escape_v_string(s string) string {
	return s.replace('\\', '\\\\').replace("'", "\\'").replace('\n', '\\n')
}

fn generate_control_snippet(item CatalogItem, props ControlProps, theme_name string) string {
	safe_text := escape_v_string(props.text)
	mut body := item.snippet_tpl.replace('{{TEXT}}', safe_text).replace('{{WIDTH}}',
		props.width.str())
	if !item.supports_width {
		body = body.replace('\n\t.width(${props.width})', '')
	}

	mut lines := []string{}
	lines << 'import simplegui'
	lines << ''
	lines << "mut win := simplegui.new_simple_window('Storybook Preview', 640, 420)"
	lines << "win.set_theme('${escape_v_string(theme_name)}')"
	lines << body
	if !props.enabled {
		lines << "win.set_control_enabled('${item.ctrl_name}', false)"
	}
	if !props.visible {
		lines << "win.set_control_visible('${item.ctrl_name}', false)"
	}
	if props.error_text.trim_space() != '' {
		lines << "win.set_error('${item.ctrl_name}', '${escape_v_string(props.error_text)}')"
	}
	lines << 'win.run()'
	return lines.join('\n')
}

fn init_storybook_state() &StorybookState {
	catalog := storybook_catalog()
	mut props := map[string]ControlProps{}
	for item in catalog {
		props[item.id] = ControlProps{
			text:       item.default_text
			width:      item.default_width
			enabled:    true
			visible:    true
			error_text: ''
		}
	}
	return &StorybookState{
		catalog:         catalog
		filtered:        catalog.clone()
		selected_id:     'input'
		category_filter: 'All Categories'
		search_query:    ''
		theme_name:      'Tokyo Night'
		props:           props
	}
}

fn verify_storybook_logic() {
	cats := storybook_categories()
	assert cats.len == 7
	assert 'Standard Inputs' in cats
	assert 'Buttons & Toggles' in cats
	assert 'Pickers & Sliders' in cats
	assert 'Data & Grids' in cats
	assert 'Charts & Telemetry' in cats
	assert 'Layout & Navigation' in cats
	assert 'God-Mode & VFX' in cats

	state := init_storybook_state()
	assert state.catalog.len >= 35
	for cat in cats {
		by_cat := filter_catalog(state.catalog, cat, '')
		assert by_cat.len >= 5, 'Expected at least 5 controls in category ${cat}'
	}

	// Search filtering checks
	res_knob := filter_catalog(state.catalog, 'All Categories', 'knob')
	assert res_knob.len == 1 && res_knob[0].id == 'knob'

	res_vfx_radar := filter_catalog(state.catalog, 'God-Mode & VFX', 'radar')
	assert res_vfx_radar.len == 1 && res_vfx_radar[0].id == 'polar_radar'

	// Snippet generation checks
	item := find_catalog_item(state.catalog, 'input') or { panic('missing input item') }
	snippet := generate_control_snippet(item, ControlProps{
		text:       'Synthetic Demo'
		width:      410
		enabled:    false
		visible:    true
		error_text: 'Invalid entry'
	}, 'Nord Arctic')
	assert snippet.contains("win.set_theme('Nord Arctic')")
	assert snippet.contains("win.add_input('my_input', 'Synthetic Demo')")
	assert snippet.contains('.width(410)')
	assert snippet.contains("win.set_control_enabled('pv_input', false)")
	assert snippet.contains("win.set_error('pv_input', 'Invalid entry')")

	// Theme resolution checks across all 50+ themes
	themes := simplegui.list_themes()
	assert themes.len >= 50
	assert resolve_theme_selection(themes, '0') == themes[0]
	assert resolve_theme_selection(themes, 'tokyo night') == 'Tokyo Night'

	println('STORYBOOK_CATALOG_VERIFY_OK')
}

fn log_event(mut state StorybookState, mut w simplegui.SimpleWindow, source string, kind string, detail string) {
	state.event_seq++
	level := match kind {
		'ERROR' { 3 }
		'PROP' { 4 }
		'THEME' { 2 }
		else { 1 }
	}
	w.append_console('event_console', '#${state.event_seq:02d} [${kind}] ${source}: ${detail}\n',
		level)
}

fn sync_inspector_and_stage(mut state StorybookState, mut w simplegui.SimpleWindow) {
	item := find_catalog_item(state.catalog, state.selected_id) or { return }
	props := state.props[item.id] or {
		ControlProps{
			text:       item.default_text
			width:      item.default_width
			enabled:    true
			visible:    true
			error_text: ''
		}
	}

	state.syncing_ui = true
	defer {
		state.syncing_ui = false
	}

	// Update stage headers
	w.set_text('lbl_stage_title', 'Live Preview: ${item.title}')
	w.set_text('lbl_stage_api', '${item.category}  |  win.${item.api_name}(...)')
	w.set_text('lbl_stage_desc', item.description)

	// Show only the active preview control (and respect its visible prop)
	for c in state.catalog {
		is_active := c.id == item.id
		w.set_control_visible(c.ctrl_name, is_active && props.visible)
	}

	// Apply live props to the active preview control
	w.set_control_enabled(item.ctrl_name, props.enabled)
	if item.supports_width {
		w.set_control_width(item.ctrl_name, props.width)
	}
	if item.supports_text {
		w.set_control_text(item.ctrl_name, props.text)
	}
	if props.error_text.trim_space() != '' {
		w.set_error(item.ctrl_name, props.error_text)
		w.set_text('lbl_stage_error_banner', 'Inline Error: ${props.error_text}')
		w.set_control_visible('lbl_stage_error_banner', true)
	} else {
		w.clear_error(item.ctrl_name)
		w.set_text('lbl_stage_error_banner', '')
		w.set_control_visible('lbl_stage_error_banner', false)
	}

	if !props.visible {
		w.set_text('lbl_stage_hidden_note',
			'Control is currently hidden (visible = false). Toggle "Visible on Stage" to show.')
		w.set_control_visible('lbl_stage_hidden_note', true)
	} else {
		w.set_text('lbl_stage_hidden_note', '')
		w.set_control_visible('lbl_stage_hidden_note', false)
	}

	// Sync inspector inputs
	w.set_text('prop_text', props.text)
	w.set_control_enabled('prop_text', item.supports_text)
	w.set_text('lbl_prop_width', 'Width: ${props.width} px')
	w.set_control_value('prop_width', props.width.str())
	w.set_control_enabled('prop_width', item.supports_width)
	w.set_checked('prop_enabled', props.enabled)
	w.set_checked('prop_visible', props.visible)
	w.set_text('prop_error', props.error_text)

	// Update metadata grid
	w.set_property_grid_value('prop_meta_grid', 'Control ID', item.ctrl_name)
	w.set_property_grid_value('prop_meta_grid', 'Category', item.category)
	w.set_property_grid_value('prop_meta_grid', 'API Call', 'win.${item.api_name}()')
	w.set_property_grid_value('prop_meta_grid', 'Width', '${props.width} px')
	w.set_property_grid_value('prop_meta_grid', 'State', if props.enabled {
		'Enabled'
	} else {
		'Disabled'
	})
	w.set_property_grid_value('prop_meta_grid', 'Visible', if props.visible {
		'Yes'
	} else {
		'No'
	})
	w.set_property_grid_value('prop_meta_grid', 'Theme', state.theme_name)

	// Update live V code snippet
	snippet := generate_control_snippet(item, props, state.theme_name)
	w.set_code_view_text('snippet_view', snippet)

	w.set_status('Inspecting ${item.title} (${item.category}) · Theme: ${state.theme_name}')
}

fn refresh_catalog_list(mut state StorybookState, mut w simplegui.SimpleWindow) {
	state.filtered = filter_catalog(state.catalog, state.category_filter, state.search_query)
	mut labels := []string{cap: state.filtered.len}
	for item in state.filtered {
		labels << format_catalog_label(item)
	}
	w.update_list_items('catalog_list', labels)
	w.set_text('lbl_catalog_count', 'Showing ${state.filtered.len} of ${state.catalog.len} controls')
}

fn apply_storybook_theme(mut state StorybookState, mut w simplegui.SimpleWindow, chosen_theme string) {
	th := simplegui.get_theme(chosen_theme)
	state.theme_name = th.name
	w.set_theme(th.name)
	w.set_control_font_color('storybook_heading', th.accent_color)
	w.set_control_font_color('storybook_sub', th.secondary_accent)
	w.set_control_font_color('lbl_stage_title', th.accent_color)
	w.set_control_font_color('lbl_stage_api', th.secondary_accent)
	w.set_text('lbl_theme_tier', 'Tier: ${th.tier_label} · ' + if th.is_dark {
		'Dark'
	} else {
		'Light'
	})
	w.set_property_grid_value('prop_meta_grid', 'Theme', th.name)

	if item := find_catalog_item(state.catalog, state.selected_id) {
		props := state.props[item.id] or { ControlProps{} }
		w.set_code_view_text('snippet_view', generate_control_snippet(item, props, th.name))
	}
}

fn build_preview_stage_controls(mut win simplegui.SimpleWindow) {
	// Standard Inputs
	win.begin_row('slot_input')
	win.add_input('pv_input', 'Ada Lovelace')
	win.end_row()

	win.begin_row('slot_password')
	win.add_password('pv_password', 'demo-pass-2026')
	win.end_row()

	win.begin_row('slot_search')
	win.add_search_field('pv_search', 'Filter components...')
	win.end_row()

	win.begin_row('slot_textarea')
	win.add_textarea('pv_textarea', 'Native NSTextView editor.\nSupports multi-line editing and live styling.')
		.height(90)
	win.end_row()

	win.begin_row('slot_token_field')
	win.add_token_field('pv_token_field', 'vlang,macos,appkit,metal')
	win.end_row()

	// Buttons & Toggles
	win.begin_row('slot_button')
	win.add_button('pv_button', 'Deploy Release')
	win.end_row()

	win.begin_row('slot_badge_button')
	win.add_badge_button('pv_badge_button', 'Build Alerts', 4, '#ef4444')
	win.end_row()

	win.begin_row('slot_checkbox')
	win.add_checkbox('pv_checkbox', 'Enable Hardware Acceleration', true)
	win.end_row()

	// makeSwitchWithName wraps label + NSSwitch in an internal NSStackView
	win.add_switch('pv_switch', 'Live Hot Reload', true)

	win.begin_row('slot_radio_group')
	win.add_radio_group('pv_radio_group', ['ARM64 Native', 'Universal Binary', 'Debug Build'],
		'ARM64 Native')
	win.end_row()

	// Pickers & Sliders
	win.begin_row('slot_dropdown')
	win.add_dropdown('pv_dropdown', ['Production', 'Staging', 'Preview', 'Local'], 'Production')
	win.end_row()

	win.begin_row('slot_segmented')
	win.add_segmented_control('pv_segmented', ['Overview', 'Inspector', 'Console', 'Export'],
		'Overview')
	win.end_row()

	win.begin_row('slot_slider')
	win.add_slider('pv_slider', 68)
	win.end_row()

	win.begin_row('slot_knob')
	win.add_knob('pv_knob', 72)
	win.end_row()

	win.begin_row('slot_date_picker')
	win.add_date_picker('pv_date_picker', '2026-10-20')
	win.end_row()

	win.begin_row('slot_color_well')
	win.add_color_well('pv_color_well', '#38bdf8')
	win.end_row()

	win.begin_row('slot_rating')
	win.add_rating('pv_rating', 4)
	win.end_row()

	// Data & Grids
	win.begin_row('slot_list_box')
	win.add_list_box('pv_list_box', ['Core Engine', 'Theme Presets', 'Event Bus', 'Layout Engine'])
		.height(110)
	win.end_row()

	win.begin_row('slot_table')
	win.add_table('pv_table', ['Module', 'Framework', 'Status']).height(120)
	win.set_table_rows('pv_table', [
		['Window', 'AppKit', 'Ready'],
		['Themes', 'Metal FX', 'Active'],
		['Controls', 'Cocoa', 'Ready'],
	])
	win.end_row()

	win.begin_row('slot_property_grid')
	win.add_property_grid('pv_property_grid', {
		'Renderer': 'Metal 3'
		'Target':   'macOS 14+'
		'FPS':      '120 Hz'
	})
	win.end_row()

	win.begin_row('slot_stat_card')
	win.add_stat_card('pv_stat_card', 'Frame Pacing', '120 FPS', '+14% vs target', 'success')
	win.end_row()

	win.begin_row('slot_badge')
	win.add_badge('pv_badge', 'NATIVE READY', 'success')
	win.end_row()

	// Charts & Telemetry
	win.begin_row('slot_chart')
	win.add_chart('pv_chart', 'area', 130)
	win.set_chart_data('pv_chart', [24.0, 38.0, 34.0, 56.0, 52.0, 74.0, 88.0, 94.0])
	win.end_row()

	win.begin_row('slot_sparkline')
	win.add_sparkline('pv_sparkline', [18.0, 26.0, 22.0, 41.0, 37.0, 55.0, 68.0, 79.0], 70)
	win.end_row()

	win.begin_row('slot_radial_gauge')
	win.add_radial_gauge('pv_radial_gauge', 'GPU Load', 78.5, 0.0, 100.0, '%')
	win.end_row()

	win.begin_row('slot_progress')
	win.add_progress_indicator('pv_progress', 74)
	win.end_row()

	win.begin_row('slot_activity_rings')
	win.add_activity_rings('pv_activity_rings', [88.0, 74.0, 96.0], ['#f43f5e', '#10b981', '#38bdf8'],
		110)
	win.end_row()

	// Layout & Navigation
	win.begin_row('slot_tabs')
	win.add_tabs('pv_tabs', ['General', 'Appearance', 'Bindings', 'Preview'])
	win.end_row()

	win.begin_row('slot_breadcrumbs')
	win.add_breadcrumbs('pv_breadcrumbs', ['Workspace', 'Components', 'Buttons', 'Primary'])
	win.end_row()

	win.begin_row('slot_pagination')
	win.add_pagination('pv_pagination', 8, 2)
	win.end_row()

	win.begin_row('slot_wizard_stepper')
	win.add_wizard_stepper('pv_wizard_stepper', ['Select', 'Configure', 'Preview', 'Export'],
		2)
	win.end_row()

	win.begin_row('slot_banner')
	win.add_banner('pv_banner', 'All native AppKit controls initialized at 120Hz.', 'info')
	win.end_row()

	// God-Mode & VFX
	win.begin_row('slot_shader_canvas')
	win.add_shader_canvas('pv_shader_canvas', 'tesseract_4d', 140)
	win.end_row()

	win.begin_row('slot_particle_emitter')
	win.add_particle_emitter('pv_particle_emitter', 'supernova_burst', 48, 140)
	win.end_row()

	win.begin_row('slot_hologram_card')
	win.add_hologram_card('pv_hologram_card', 'QUANTUM CORE', 'Ray-Marched Shader', '120 FPS',
		'EDR', 'iridescent_foil', 120)
	win.end_row()

	win.begin_row('slot_nixie_display')
	win.add_nixie_display('pv_nixie_display', 'SYSTEM CLOCK', '084.20 Hz', 'amber_tube', 86)
	win.end_row()

	win.begin_row('slot_polar_radar')
	win.add_polar_radar_sonar('pv_polar_radar', 'LIDAR SWEEP', 1.2, 5, 140)
	win.end_row()
}

fn wire_stage_control_events(mut state StorybookState, mut win simplegui.SimpleWindow) {
	for item in state.catalog {
		id := item.id
		title := item.title
		ctrl := item.ctrl_name
		win.on_click(ctrl, fn [mut state, title] (mut w simplegui.SimpleWindow) {
			log_event(mut state, mut w, title, 'CLICK', 'Triggered click interaction')
		})
		win.on_change(ctrl, fn [mut state, id, title] (mut w simplegui.SimpleWindow, val string) {
			if state.syncing_ui || !state.ready {
				return
			}
			log_event(mut state, mut w, title, 'CHANGE', 'value = "${val}"')
			mut cur := state.props[id] or { ControlProps{} }
			cur.text = val
			state.props[id] = cur
			if state.selected_id == id {
				if found_item := find_catalog_item(state.catalog, id) {
					if found_item.supports_text {
						state.syncing_ui = true
						w.set_text('prop_text', val)
						state.syncing_ui = false
					}
					w.set_code_view_text('snippet_view', generate_control_snippet(found_item,
						cur, state.theme_name))
				}
			}
		})
	}
}

fn main() {
	if '--verify-catalog' in os.args {
		verify_storybook_logic()
		return
	}

	mut state := init_storybook_state()
	screenshot_mode := os.getenv('SCREENSHOT_MODE') == '1'
	if !screenshot_mode {
		saved := simplegui.get_saved_theme()
		if saved != '' {
			state.theme_name = simplegui.get_theme(saved).name
		}
	}

	all_themes := simplegui.list_themes()
	mut cat_options := ['All Categories']
	for cat in storybook_categories() {
		cat_options << cat
	}

	mut win := simplegui.new_simple_window('SimpleGUI Component Storybook Studio', 1440, 920)
	win.set_theme(state.theme_name)
	win.set_padding(12)
	win.set_spacing(8)

	// Header
	win.add_label('storybook_heading', 'SimpleGUI Component Storybook & Live Props Studio')
		.bold(true)
		.font_size(18)
	win.add_label('storybook_sub',
		'Explore 37 native controls across 7 categories, tune live props & 50+ themes, inspect events, and copy V code.')
		.font_size(11)

	win.add_toolbar_item('tb_copy', 'Copy V Code', 'Copy live V snippet to clipboard',
		'doc.on.doc')
	win.add_toolbar_item('tb_reset', 'Reset Props', 'Reset selected control props to defaults',
		'arrow.counterclockwise')
	win.add_toolbar_item('tb_clear_log', 'Clear Events', 'Clear the live event stream console',
		'trash')

	win.add_separator()

	// 3-Column Studio Workspace
	win.begin_row('main_workspace')

	// ── LEFT COLUMN: Searchable Control Catalog ───────────────────────────────
	win.begin_group_box('grp_catalog', '📚 Control Catalog')
	win.add_label('lbl_cat_filter', 'Category Filter:').bold(true).font_size(11)
	win.add_dropdown('cat_filter', cat_options, 'All Categories').width(280)
	win.add_search_field('catalog_search', 'Search controls or API...').width(280)
	win.add_label('lbl_catalog_count',
		'Showing ${state.filtered.len} of ${state.catalog.len} controls').font_size(11)

	mut initial_labels := []string{cap: state.filtered.len}
	for item in state.filtered {
		initial_labels << format_catalog_label(item)
	}
	win.add_list_box('catalog_list', initial_labels).width(280).height(540)
	win.end_group_box()

	// ── CENTER COLUMN: Live Stage, V Code Snippet, Event Stream ───────────────
	win.begin_group_box('grp_center', '🎬 Live Stage & Output')

	// Stage Header
	win.add_label('lbl_stage_title', 'Live Preview: Text Input').bold(true).font_size(15)
	win.add_label('lbl_stage_api', 'Standard Inputs  |  win.add_input(...)').font_size(11)
	win.add_label('lbl_stage_desc', 'Native NSTextField single-line editable text field.')
		.font_size(11)

	// Stage Viewport
	win.begin_group_box('grp_stage_viewport', 'Interactive Preview Stage')
	build_preview_stage_controls(mut win)
	win.begin_row('slot_stage_hidden_note')
	win.add_label('lbl_stage_hidden_note', '').font_size(11)
	win.end_row()
	win.begin_row('slot_stage_error_banner')
	win.add_label('lbl_stage_error_banner', '').font_size(11).font_color('#ef4444')
	win.end_row()
	win.end_group_box()
	win.set_control_width('grp_stage_viewport', 640)

	// Auto-Updating V Code Snippet
	win.begin_group_box('grp_snippet', '💻 Live V Code Snippet')
	win.begin_row('row_snippet_hdr')
	win.add_label('lbl_snippet_info', 'Auto-updates from selected control & Knobs / Props:')
		.font_size(11)
	win.add_button('btn_copy_snippet', '📋 Copy V Code')
	win.end_row()
	win.add_code_view('snippet_view', 'v', '', 180).width(616)
	win.end_group_box()

	// Live Event Stream Log
	win.begin_group_box('grp_events', '⚡ Live Event Stream')
	win.begin_row('row_events_hdr')
	win.add_label('lbl_events_info',
		'Captures live click, change, prop, and theme events from the stage:').font_size(11)
	win.add_button('btn_clear_events', 'Clear Log')
	win.end_row()
	win.add_console('event_console', 110).width(616)
	win.end_group_box()

	win.end_group_box()

	// ── RIGHT COLUMN: Live Knobs / Props Inspector ────────────────────────────
	win.begin_group_box('grp_props', '🎛️ Knobs / Props Inspector')

	win.add_label('lbl_prop_theme', 'Theme (50+ Presets):').bold(true).font_size(12)
	win.add_dropdown('prop_theme', all_themes, state.theme_name).width(320)
	win.add_label('lbl_theme_tier', '').font_size(11)

	win.add_separator()

	win.add_label('lbl_prop_text', 'Text / Label:').bold(true).font_size(12)
	win.add_input('prop_text', 'Ada Lovelace').width(320)

	win.add_label('lbl_prop_width', 'Width: 340 px').bold(true).font_size(12)
	win.add_slider('prop_width', 340).range(120.0, 560.0).width(320)

	win.add_checkbox('prop_enabled', 'Enabled (interactive)', true)
	win.add_checkbox('prop_visible', 'Visible on Stage', true)

	win.add_separator()

	win.add_label('lbl_prop_error', 'Inline Error Text:').bold(true).font_size(12)
	win.add_input('prop_error', '').width(320)
	win.begin_row('row_err_actions')
	win.add_button('btn_sample_error', 'Sample Error')
	win.add_button('btn_clear_error', 'Clear Error')
	win.add_button('btn_reset_props', '↺ Reset')
	win.end_row()

	win.add_separator()

	win.add_label('lbl_meta_title', 'Selected Control Inspector:').bold(true).font_size(12)
	win.add_property_grid('prop_meta_grid', {
		'Control ID': 'pv_input'
		'Category':   'Standard Inputs'
		'API Call':   'win.add_input()'
		'Width':      '340 px'
		'State':      'Enabled'
		'Visible':    'Yes'
		'Theme':      state.theme_name
	}).width(300)

	win.end_group_box()
	win.end_row()

	// Wire Stage Interactions -> Event Stream
	wire_stage_control_events(mut state, mut win)

	// Category Dropdown Filter
	win.on_change('cat_filter', fn [mut state, cat_options] (mut w simplegui.SimpleWindow, val string) {
		if !state.ready {
			return
		}
		chosen := resolve_category_selection(cat_options, val)
		state.category_filter = chosen
		refresh_catalog_list(mut state, mut w)
		log_event(mut state, mut w, 'Catalog', 'FILTER', 'category = "${chosen}" (${state.filtered.len} matches)')
		if state.filtered.len > 0 {
			state.selected_id = state.filtered[0].id
			sync_inspector_and_stage(mut state, mut w)
		}
	})

	// Search Field Filter
	win.on_change('catalog_search', fn [mut state] (mut w simplegui.SimpleWindow, query string) {
		if !state.ready {
			return
		}
		state.search_query = query
		refresh_catalog_list(mut state, mut w)
		if state.filtered.len > 0 {
			mut still_present := false
			for item in state.filtered {
				if item.id == state.selected_id {
					still_present = true
					break
				}
			}
			if !still_present {
				state.selected_id = state.filtered[0].id
				sync_inspector_and_stage(mut state, mut w)
			}
		}
	})

	// Catalog Selection
	win.on_change('catalog_list', fn [mut state] (mut w simplegui.SimpleWindow, val string) {
		if !state.ready || state.filtered.len == 0 {
			return
		}
		mut picked_idx := -1
		if val.len > 0 && val.bytes().all(it >= `0` && it <= `9`) {
			idx := val.int()
			if idx >= 0 && idx < state.filtered.len {
				picked_idx = idx
			}
		}
		if picked_idx < 0 {
			sel_text := w.get_list_selected_text('catalog_list')
			for idx, item in state.filtered {
				if format_catalog_label(item) == sel_text || format_catalog_label(item) == val {
					picked_idx = idx
					break
				}
			}
		}
		if picked_idx < 0 || picked_idx >= state.filtered.len {
			return
		}
		chosen := state.filtered[picked_idx]
		state.selected_id = chosen.id
		sync_inspector_and_stage(mut state, mut w)
		log_event(mut state, mut w, chosen.title, 'SELECT', '${chosen.category} · win.${chosen.api_name}()')
	})

	// Knobs / Props: Theme Dropdown
	win.on_change('prop_theme', fn [mut state, all_themes] (mut w simplegui.SimpleWindow, val string) {
		if !state.ready {
			return
		}
		chosen := resolve_theme_selection(all_themes, val)
		if chosen == '' {
			return
		}
		apply_storybook_theme(mut state, mut w, chosen)
		log_event(mut state, mut w, 'Theme', 'THEME', 'Switched to "${state.theme_name}"')
	})

	// Knobs / Props: Text / Label
	win.on_change('prop_text', fn [mut state] (mut w simplegui.SimpleWindow, val string) {
		if state.syncing_ui || !state.ready {
			return
		}
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		mut props := state.props[item.id] or { ControlProps{} }
		props.text = val
		state.props[item.id] = props
		if item.supports_text {
			w.set_control_text(item.ctrl_name, val)
		}
		w.set_code_view_text('snippet_view', generate_control_snippet(item, props, state.theme_name))
		log_event(mut state, mut w, item.title, 'PROP', 'text = "${val}"')
	})

	// Knobs / Props: Width Slider
	win.on_change('prop_width', fn [mut state] (mut w simplegui.SimpleWindow, val string) {
		if state.syncing_ui || !state.ready {
			return
		}
		width := val.f64()
		w_px := int(width)
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		mut props := state.props[item.id] or { ControlProps{} }
		props.width = if w_px >= 120 { w_px } else { 120 }
		state.props[item.id] = props
		w.set_text('lbl_prop_width', 'Width: ${props.width} px')
		w.set_property_grid_value('prop_meta_grid', 'Width', '${props.width} px')
		if item.supports_width {
			w.set_control_width(item.ctrl_name, props.width)
		}
		w.set_code_view_text('snippet_view', generate_control_snippet(item, props, state.theme_name))
		log_event(mut state, mut w, item.title, 'PROP', 'width = ${props.width}px')
	})

	// Knobs / Props: Enabled Checkbox
	win.on_change('prop_enabled', fn [mut state] (mut w simplegui.SimpleWindow, val string) {
		if state.syncing_ui || !state.ready {
			return
		}
		enabled := val == 'true' || val == '1'
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		mut props := state.props[item.id] or { ControlProps{} }
		props.enabled = enabled
		state.props[item.id] = props
		w.set_control_enabled(item.ctrl_name, enabled)
		w.set_property_grid_value('prop_meta_grid', 'State', if enabled {
			'Enabled'
		} else {
			'Disabled'
		})
		w.set_code_view_text('snippet_view', generate_control_snippet(item, props, state.theme_name))
		log_event(mut state, mut w, item.title, 'PROP', 'enabled = ${enabled}')
	})

	// Knobs / Props: Visible Checkbox
	win.on_change('prop_visible', fn [mut state] (mut w simplegui.SimpleWindow, val string) {
		if state.syncing_ui || !state.ready {
			return
		}
		visible := val == 'true' || val == '1'
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		mut props := state.props[item.id] or { ControlProps{} }
		props.visible = visible
		state.props[item.id] = props
		w.set_control_visible(item.ctrl_name, visible)
		w.set_control_visible('lbl_stage_hidden_note', !visible)
		if !visible {
			w.set_text('lbl_stage_hidden_note',
				'Control is currently hidden (visible = false). Toggle "Visible on Stage" to show.')
		}
		w.set_property_grid_value('prop_meta_grid', 'Visible', if visible { 'Yes' } else { 'No' })
		w.set_code_view_text('snippet_view', generate_control_snippet(item, props, state.theme_name))
		log_event(mut state, mut w, item.title, 'PROP', 'visible = ${visible}')
	})

	// Knobs / Props: Inline Error Text
	win.on_change('prop_error', fn [mut state] (mut w simplegui.SimpleWindow, val string) {
		if state.syncing_ui || !state.ready {
			return
		}
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		mut props := state.props[item.id] or { ControlProps{} }
		props.error_text = val
		state.props[item.id] = props
		if val.trim_space() != '' {
			w.set_error(item.ctrl_name, val)
			w.set_text('lbl_stage_error_banner', 'Inline Error: ${val}')
			w.set_control_visible('lbl_stage_error_banner', true)
			log_event(mut state, mut w, item.title, 'ERROR', 'error = "${val}"')
		} else {
			w.clear_error(item.ctrl_name)
			w.set_text('lbl_stage_error_banner', '')
			w.set_control_visible('lbl_stage_error_banner', false)
		}
		w.set_code_view_text('snippet_view', generate_control_snippet(item, props, state.theme_name))
	})

	// Error Quick Actions & Reset Props
	win.on_click('btn_sample_error', fn [mut state] (mut w simplegui.SimpleWindow) {
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		mut props := state.props[item.id] or { ControlProps{} }
		props.error_text = 'Validation required before submit'
		state.props[item.id] = props
		sync_inspector_and_stage(mut state, mut w)
		log_event(mut state, mut w, item.title, 'ERROR', 'Injected sample inline error')
	})

	win.on_click('btn_clear_error', fn [mut state] (mut w simplegui.SimpleWindow) {
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		mut props := state.props[item.id] or { ControlProps{} }
		props.error_text = ''
		state.props[item.id] = props
		sync_inspector_and_stage(mut state, mut w)
		log_event(mut state, mut w, item.title, 'PROP', 'Cleared inline error')
	})

	reset_props_fn := fn [mut state] (mut w simplegui.SimpleWindow) {
		item := find_catalog_item(state.catalog, state.selected_id) or { return }
		state.props[item.id] = ControlProps{
			text:       item.default_text
			width:      item.default_width
			enabled:    true
			visible:    true
			error_text: ''
		}
		sync_inspector_and_stage(mut state, mut w)
		log_event(mut state, mut w, item.title, 'PROP', 'Reset props to defaults')
	}
	win.on_click('btn_reset_props', reset_props_fn)
	win.on_toolbar_click('tb_reset', reset_props_fn)

	// Copy V Code Snippet
	copy_snippet_fn := fn [mut state] (mut w simplegui.SimpleWindow) {
		code := w.get_code_view_text('snippet_view')
		w.copy_to_clipboard(code)
		w.toast_success('Copied V code snippet to clipboard')
		log_event(mut state, mut w, 'Snippet', 'COPY', 'Copied ${code.len} chars to clipboard')
	}
	win.on_click('btn_copy_snippet', copy_snippet_fn)
	win.on_toolbar_click('tb_copy', copy_snippet_fn)

	// Clear Event Stream
	clear_log_fn := fn [mut state] (mut w simplegui.SimpleWindow) {
		w.clear_console('event_console')
		state.event_seq = 0
		w.set_status('Event stream log cleared.')
	}
	win.on_click('btn_clear_events', clear_log_fn)
	win.on_toolbar_click('tb_clear_log', clear_log_fn)

	// Initial UI sync & welcome event log
	apply_storybook_theme(mut state, mut win, state.theme_name)
	sync_inspector_and_stage(mut state, mut win)
	log_event(mut state, mut win, 'Storybook', 'INIT', 'Catalog ready (${state.catalog.len} controls, ${all_themes.len} themes)')
	log_event(mut state, mut win, 'Text Input', 'SELECT', 'Standard Inputs · win.add_input()')
	win.after(250, fn [mut state] (mut w simplegui.SimpleWindow) {
		state.ready = true
	})

	// Automated Screenshot Capture (`SIMPLEGUI_CAPTURE`)
	capture_path := os.getenv('SIMPLEGUI_CAPTURE')
	if capture_path != '' {
		win.after(1200, fn [capture_path] (mut w simplegui.SimpleWindow) {
			w.capture_screenshot(capture_path)
			w.after(400, fn (mut w2 simplegui.SimpleWindow) {
				w2.close()
			})
		})
	}

	win.run()
}

module main

import simplegui

fn test_sf_symbol_catalog_and_listing() {
	all := simplegui.sf_symbol_catalog()
	assert all.len >= 50

	for sym in all {
		assert sym.name.trim_space() != ''
		assert sym.category.trim_space() != ''
		assert sym.keywords.trim_space() != ''
	}

	assert simplegui.list_sf_symbols('').len == all.len
	assert simplegui.list_sf_symbols('all').len == all.len

	cats := simplegui.list_sf_symbol_categories()
	assert 'All' in cats
	assert 'Actions' in cats
	assert 'Design' in cats
	assert 'Developer' in cats

	actions := simplegui.list_sf_symbols('Actions')
	assert actions.len > 0
	assert actions.all(it.category == 'Actions')

	actions_ci := simplegui.list_sf_symbols('actions')
	assert actions_ci.len == actions.len
}

fn test_sf_symbol_search_and_snippet() {
	save_matches := simplegui.search_sf_symbols('save')
	assert save_matches.len > 0
	assert save_matches.any(it.name == 'square.and.arrow.down')

	multi_token := simplegui.search_sf_symbols('theme palette')
	assert multi_token.len > 0
	assert multi_token.any(it.name == 'paintpalette.fill')

	empty_query := simplegui.search_sf_symbols('   ')
	assert empty_query.len == simplegui.sf_symbol_catalog().len

	none_found := simplegui.search_sf_symbols('zzzz_nonexistent_symbol_xyz')
	assert none_found.len == 0

	assert simplegui.sf_symbol_snippet('sparkles') == ".icon('sparkles')"
	assert simplegui.sf_symbol_snippet('  plus  ') == ".icon('plus')"
}

fn test_icon_fluent_chaining_headless() {
	mut win := simplegui.SimpleWindow{}
	win.add_button('btn_save', 'Save').icon('square.and.arrow.down')
	assert win.has_control('btn_save')

	win.set_control_icon('btn_save', 'checkmark.circle.fill')
	ctrl := win.control('btn_save').icon('sparkles').set_tooltip('Save file')
	assert ctrl.name == 'btn_save'
}

fn test_icon_native_bridge_on_window() {
	mut win := simplegui.new_simple_window('SF Symbols Bridge Test', 360, 240)
	win.add_button('btn_deploy', 'Deploy').icon('paperplane.fill')
	win.add_button('btn_clear', 'Clear')
	win.set_control_icon('btn_clear', 'trash')
	win.control('btn_deploy').icon('sparkles')
	win.add_image('img_badge', '')
	win.set_control_icon('img_badge', 'checkmark.seal.fill')

	// Clearing icon and handling unknown controls must remain safe
	win.set_control_icon('btn_clear', '')
	win.set_control_icon('nonexistent_ctrl', 'plus')
	assert win.has_control('btn_deploy')
	assert win.has_control('btn_clear')
}

fn test_theme_studio_contrast_and_export_roundtrip() {
	themes := simplegui.list_themes()
	assert themes.len >= 50

	mut custom := simplegui.get_theme('Tokyo Night')
	custom.name = 'Studio Synthetic Test'
	custom.background_color = '#000000'
	custom.card_background = '#000000'
	custom.font_color = '#000000'
	custom.fx.glow = true
	custom.fx.glow_intensity = 88

	bad_audit := simplegui.audit_theme_contrast(custom)
	assert bad_audit.len == 6
	assert bad_audit[0].ratio == 1.0
	assert bad_audit[0].aa == false
	assert bad_audit[0].aaa == false
	assert bad_audit[0].nudged != '#000000'

	custom.font_color = '#ffffff'
	good_audit := simplegui.audit_theme_contrast(custom)
	assert good_audit[0].ratio == 21.0
	assert good_audit[0].aa == true
	assert good_audit[0].aaa == true

	json_str := simplegui.export_ccfm_theme_json(custom)
	assert json_str.contains('"name": "Studio Synthetic Test"')
	assert json_str.contains('"glowIntensity": 88')

	share_code := simplegui.export_ccfm_share_code(custom)
	assert share_code.starts_with('CCFM-THEME-v1:')

	decoded := simplegui.import_ccfm_share_code(share_code) or {
		assert false, 'import_ccfm_share_code failed: ${err}'
		return
	}
	assert decoded.name == 'Studio Synthetic Test'
	assert decoded.background_color == '#000000'
	assert decoded.font_color == '#ffffff'
	assert decoded.fx.glow_intensity == 88
}

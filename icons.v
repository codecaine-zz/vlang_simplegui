module simplegui

// SfSymbolInfo describes a curated macOS SF Symbol entry in the built-in catalog.
pub struct SfSymbolInfo {
pub:
	name     string
	category string
	keywords string
}

// set_control_icon attaches an SF Symbol (macOS 11+) to a named control such as an NSButton,
// NSImageView, NSSegmentedControl, or NSToolbarItem. Pass '' to clear the icon.
pub fn (win &SimpleWindow) set_control_icon(name string, symbol_name string) &SimpleWindow {
	if win.window_info != unsafe { nil } && name.trim_space() != '' {
		C.window_set_control_icon_by_name(win.window_info, name.str, symbol_name.str)
	}
	return win
}

// icon attaches an SF Symbol to the most recently created control (fluent chaining on win.last_control).
pub fn (win &SimpleWindow) icon(symbol_name string) &SimpleWindow {
	if win.last_control != '' {
		win.set_control_icon(win.last_control, symbol_name)
	}
	return win
}

// icon attaches an SF Symbol to this ControlEntry and returns it for fluent chaining.
pub fn (c &ControlEntry) icon(symbol_name string) &ControlEntry {
	if c != unsafe { nil } && c.win != unsafe { nil } && c.name != '' {
		c.win.set_control_icon(c.name, symbol_name)
	}
	return c
}

// sf_symbol_snippet returns the fluent V code snippet for attaching the given SF Symbol.
pub fn sf_symbol_snippet(symbol_name string) string {
	trimmed := symbol_name.trim_space()
	return ".icon('${trimmed}')"
}

// sf_symbol_catalog returns the curated built-in catalog of macOS SF Symbols.
pub fn sf_symbol_catalog() []SfSymbolInfo {
	return [
		// Actions
		SfSymbolInfo{
			name:     'plus'
			category: 'Actions'
			keywords: 'add new create insert'
		},
		SfSymbolInfo{
			name:     'plus.circle.fill'
			category: 'Actions'
			keywords: 'add new create circle'
		},
		SfSymbolInfo{
			name:     'minus.circle'
			category: 'Actions'
			keywords: 'remove subtract delete'
		},
		SfSymbolInfo{
			name:     'trash'
			category: 'Actions'
			keywords: 'delete remove bin clear'
		},
		SfSymbolInfo{
			name:     'pencil'
			category: 'Actions'
			keywords: 'edit rename modify write'
		},
		SfSymbolInfo{
			name:     'square.and.arrow.down'
			category: 'Actions'
			keywords: 'save download export store'
		},
		SfSymbolInfo{
			name:     'square.and.arrow.up'
			category: 'Actions'
			keywords: 'share export upload send'
		},
		SfSymbolInfo{
			name:     'doc.on.doc'
			category: 'Actions'
			keywords: 'copy duplicate clone clipboard'
		},
		SfSymbolInfo{
			name:     'doc.on.clipboard'
			category: 'Actions'
			keywords: 'paste clipboard insert'
		},
		SfSymbolInfo{
			name:     'magnifyingglass'
			category: 'Actions'
			keywords: 'search find lookup filter'
		},
		SfSymbolInfo{
			name:     'sparkle.magnifyingglass'
			category: 'Actions'
			keywords: 'inspect smart search analyze'
		},
		SfSymbolInfo{
			name:     'arrow.clockwise'
			category: 'Actions'
			keywords: 'refresh reload sync retry'
		},
		SfSymbolInfo{
			name:     'arrow.counterclockwise'
			category: 'Actions'
			keywords: 'reset undo revert restore'
		},
		SfSymbolInfo{
			name:     'slider.horizontal.3'
			category: 'Actions'
			keywords: 'filter settings preferences tune'
		},
		SfSymbolInfo{
			name:     'paperplane.fill'
			category: 'Actions'
			keywords: 'send deploy publish launch submit'
		},
		SfSymbolInfo{
			name:     'link'
			category: 'Actions'
			keywords: 'url share code copy chain'
		},
		// Design & Color
		SfSymbolInfo{
			name:     'paintbrush.fill'
			category: 'Design'
			keywords: 'theme style paint brush studio'
		},
		SfSymbolInfo{
			name:     'paintpalette.fill'
			category: 'Design'
			keywords: 'colors palette theme swatch'
		},
		SfSymbolInfo{
			name:     'eyedropper'
			category: 'Design'
			keywords: 'color picker sample hex'
		},
		SfSymbolInfo{
			name:     'sparkles'
			category: 'Design'
			keywords: 'magic glow fx shader ai highlight'
		},
		SfSymbolInfo{
			name:     'wand.and.stars'
			category: 'Design'
			keywords: 'magic auto fix enhance style'
		},
		SfSymbolInfo{
			name:     'sun.max.fill'
			category: 'Design'
			keywords: 'light mode brightness hdr glow'
		},
		SfSymbolInfo{
			name:     'moon.fill'
			category: 'Design'
			keywords: 'dark mode night theme'
		},
		SfSymbolInfo{
			name:     'circle.lefthalf.filled'
			category: 'Design'
			keywords: 'contrast wcag luminance theme'
		},
		SfSymbolInfo{
			name:     'square.stack.3d.up.fill'
			category: 'Design'
			keywords: 'layers depth card surface elevation'
		},
		SfSymbolInfo{
			name:     'rectangle.grid.2x2'
			category: 'Design'
			keywords: 'layout grid dashboard cards'
		},
		// Navigation
		SfSymbolInfo{
			name:     'chevron.left'
			category: 'Navigation'
			keywords: 'back previous arrow left'
		},
		SfSymbolInfo{
			name:     'chevron.right'
			category: 'Navigation'
			keywords: 'next forward arrow right'
		},
		SfSymbolInfo{
			name:     'chevron.up'
			category: 'Navigation'
			keywords: 'up collapse arrow'
		},
		SfSymbolInfo{
			name:     'chevron.down'
			category: 'Navigation'
			keywords: 'down expand dropdown arrow'
		},
		SfSymbolInfo{
			name:     'arrow.down.circle.fill'
			category: 'Navigation'
			keywords: 'load import download preset'
		},
		SfSymbolInfo{
			name:     'sidebar.left'
			category: 'Navigation'
			keywords: 'panel drawer dock navigation'
		},
		SfSymbolInfo{
			name:     'house.fill'
			category: 'Navigation'
			keywords: 'home start dashboard root'
		},
		SfSymbolInfo{
			name:     'list.bullet'
			category: 'Navigation'
			keywords: 'menu items list view'
		},
		// Files & Folders
		SfSymbolInfo{
			name:     'folder.fill'
			category: 'Files'
			keywords: 'directory folder open browse'
		},
		SfSymbolInfo{
			name:     'folder.badge.plus'
			category: 'Files'
			keywords: 'new folder create directory'
		},
		SfSymbolInfo{
			name:     'doc.text'
			category: 'Files'
			keywords: 'file document text json export'
		},
		SfSymbolInfo{
			name:     'doc.richtext'
			category: 'Files'
			keywords: 'report spec formatted document'
		},
		SfSymbolInfo{
			name:     'externaldrive.fill'
			category: 'Files'
			keywords: 'disk storage drive save'
		},
		SfSymbolInfo{
			name:     'archivebox.fill'
			category: 'Files'
			keywords: 'zip archive package bundle'
		},
		SfSymbolInfo{
			name:     'tray.and.arrow.down.fill'
			category: 'Files'
			keywords: 'import inbox receive'
		},
		// Developer
		SfSymbolInfo{
			name:     'terminal.fill'
			category: 'Developer'
			keywords: 'cli shell console command'
		},
		SfSymbolInfo{
			name:     'curlybraces'
			category: 'Developer'
			keywords: 'json code syntax object'
		},
		SfSymbolInfo{
			name:     'chevron.left.forwardslash.chevron.right'
			category: 'Developer'
			keywords: 'code html xml source'
		},
		SfSymbolInfo{
			name:     'hammer.fill'
			category: 'Developer'
			keywords: 'build compile tool make'
		},
		SfSymbolInfo{
			name:     'wrench.and.screwdriver.fill'
			category: 'Developer'
			keywords: 'devtools utilities repair config'
		},
		SfSymbolInfo{
			name:     'ladybug.fill'
			category: 'Developer'
			keywords: 'debug bug test inspect'
		},
		SfSymbolInfo{
			name:     'gearshape.fill'
			category: 'Developer'
			keywords: 'settings options configure preferences'
		},
		SfSymbolInfo{
			name:     'cpu'
			category: 'Developer'
			keywords: 'processor hardware tier performance'
		},
		SfSymbolInfo{
			name:     'qrcode'
			category: 'Developer'
			keywords: 'share code token matrix scan'
		},
		// Status & System
		SfSymbolInfo{
			name:     'checkmark.circle.fill'
			category: 'Status'
			keywords: 'pass ok success valid wcag aa'
		},
		SfSymbolInfo{
			name:     'checkmark.seal.fill'
			category: 'Status'
			keywords: 'verified certified aaa badge pass'
		},
		SfSymbolInfo{
			name:     'exclamationmark.triangle.fill'
			category: 'Status'
			keywords: 'warning alert caution fail contrast'
		},
		SfSymbolInfo{
			name:     'xmark.circle.fill'
			category: 'Status'
			keywords: 'error fail close cancel'
		},
		SfSymbolInfo{
			name:     'info.circle.fill'
			category: 'Status'
			keywords: 'info help details about'
		},
		SfSymbolInfo{
			name:     'bell.badge.fill'
			category: 'Status'
			keywords: 'notification alert ping'
		},
		SfSymbolInfo{
			name:     'lock.fill'
			category: 'Status'
			keywords: 'security private encrypted'
		},
		SfSymbolInfo{
			name:     'eye.fill'
			category: 'Status'
			keywords: 'preview visible show watch'
		},
		SfSymbolInfo{
			name:     'bolt.fill'
			category: 'Status'
			keywords: 'fast energy lightning power hdr'
		},
		SfSymbolInfo{
			name:     'star.fill'
			category: 'Status'
			keywords: 'favorite bookmark rating'
		},
		SfSymbolInfo{
			name:     'tag.fill'
			category: 'Status'
			keywords: 'label token name badge'
		},
		// Media
		SfSymbolInfo{
			name:     'play.fill'
			category: 'Media'
			keywords: 'run start execute playback'
		},
		SfSymbolInfo{
			name:     'pause.fill'
			category: 'Media'
			keywords: 'pause hold stop'
		},
		SfSymbolInfo{
			name:     'stop.fill'
			category: 'Media'
			keywords: 'stop halt abort'
		},
		SfSymbolInfo{
			name:     'waveform'
			category: 'Media'
			keywords: 'audio sound spectrum voice'
		},
		SfSymbolInfo{
			name:     'camera.fill'
			category: 'Media'
			keywords: 'screenshot capture photo snapshot'
		},
		SfSymbolInfo{
			name:     'photo.fill'
			category: 'Media'
			keywords: 'image picture gallery'
		},
		// Communication
		SfSymbolInfo{
			name:     'envelope.fill'
			category: 'Communication'
			keywords: 'mail email message'
		},
		SfSymbolInfo{
			name:     'bubble.left.and.bubble.right.fill'
			category: 'Communication'
			keywords: 'chat messages conversation'
		},
		SfSymbolInfo{
			name:     'person.circle.fill'
			category: 'Communication'
			keywords: 'user profile account avatar'
		},
		SfSymbolInfo{
			name:     'globe'
			category: 'Communication'
			keywords: 'web network internet region'
		},
	]
}

// list_sf_symbol_categories returns the available categories in the curated SF Symbols catalog.
pub fn list_sf_symbol_categories() []string {
	mut cats := ['All']
	for item in sf_symbol_catalog() {
		if item.category !in cats {
			cats << item.category
		}
	}
	return cats
}

// list_sf_symbols returns curated SF Symbols filtered by category ('' or 'All' returns all symbols).
pub fn list_sf_symbols(category string) []SfSymbolInfo {
	cat := category.trim_space().to_lower()
	all := sf_symbol_catalog()
	if cat == '' || cat == 'all' {
		return all
	}
	mut out := []SfSymbolInfo{}
	for item in all {
		if item.category.to_lower() == cat {
			out << item
		}
	}
	return out
}

// search_sf_symbols searches the curated SF Symbols catalog by symbol name, category, or keywords.
pub fn search_sf_symbols(query string) []SfSymbolInfo {
	trimmed := query.trim_space().to_lower()
	all := sf_symbol_catalog()
	if trimmed == '' {
		return all
	}
	tokens := trimmed.split(' ').filter(it.trim_space() != '')
	mut out := []SfSymbolInfo{}
	for item in all {
		haystack := '${item.name} ${item.category} ${item.keywords}'.to_lower()
		mut matches := true
		for tok in tokens {
			if !haystack.contains(tok) {
				matches = false
				break
			}
		}
		if matches {
			out << item
		}
	}
	return out
}

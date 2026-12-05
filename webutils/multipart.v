module webutils

import net.http

const max_multipart_parts = 1000

fn sanitize_multipart_filename(raw string) string {
	base := raw.replace('\\', '/').all_after_last('/').trim_space()
	mut buf := []u8{cap: base.len}
	for b in base.bytes() {
		if b >= 32 && b != 127 {
			buf << b
		}
	}
	clean := buf.bytestr()
	if clean == '' || clean == '.' || clean == '..' {
		return '_'
	}
	return clean
}

// parse_multipart parses an RFC 7578 multipart/form-data body. Header order
// and extra part headers are handled; part count is bounded.
fn parse_multipart(body string, boundary string, mut fields map[string][]string, mut files map[string][]http.FileData) {
	if boundary == '' {
		return
	}
	delim := '--' + boundary
	mut pos := 0
	for {
		idx := body.index_after(delim, pos) or { return }
		after := idx + delim.len
		if after <= body.len && (body[after..].starts_with('--') || body[after..].starts_with('\r\n')
			|| body[after..].starts_with('\n')) {
			pos = after
			break
		}
		pos = idx + 1
	}
	mut parts := 0
	for parts < max_multipart_parts {
		// after a delimiter: `--` ends the body, otherwise CRLF/LF starts a part
		if body[pos..].starts_with('--') {
			return
		}
		if body[pos..].starts_with('\r\n') {
			pos += 2
		} else if body[pos..].starts_with('\n') {
			pos += 1
		} else {
			return
		}
		mut search_from := pos
		mut next := -1
		mut next_after_delim := -1
		for {
			cand := body.index_after('\n' + delim, search_from) or { break }
			after := cand + 1 + delim.len
			if after <= body.len && (after == body.len || body[after..].starts_with('--')
				|| body[after..].starts_with('\r\n') || body[after..].starts_with('\n')) {
				next = if cand > pos && body[cand - 1] == `\r` { cand - 1 } else { cand }
				next_after_delim = after
				break
			}
			search_from = cand + 1
		}
		if next < 0 {
			return
		}
		part := body[pos..next]
		pos = next_after_delim
		parts++
		mut sep := part.index('\r\n\r\n') or { -1 }
		mut sep_len := 4
		if sep < 0 {
			sep = part.index('\n\n') or { continue }
			sep_len = 2
		}
		headers := part[..sep]
		data := part[sep + sep_len..]
		mut name := ''
		mut filename := ''
		mut has_filename := false
		mut ctype := 'text/plain'
		for line in headers.split('\n') {
			l := line.trim_space()
			colon := l.index(':') or { continue }
			key := l[..colon].trim_space().to_lower()
			val := l[colon + 1..].trim_space()
			if key == 'content-disposition' {
				params := parse_header_params(val)
				name = params['name'] or { '' }
				if fname := params['filename'] {
					filename = fname
					has_filename = true
				}
			} else if key == 'content-type' {
				ctype = val
			}
		}
		if name == '' {
			continue
		}
		if has_filename {
			files[name] << http.FileData{
				filename:     sanitize_multipart_filename(filename)
				content_type: ctype
				data:         data
			}
		} else {
			fields[name] << data
		}
	}
}

// parse_header_params parses `form-data; name="a"; filename="b.txt"`.
fn parse_header_params(v string) map[string]string {
	mut m := map[string]string{}
	mut i := v.index(';') or { return m }
	i++
	for i < v.len {
		for i < v.len && (v[i] == ` ` || v[i] == `;` || v[i] == `\t`) {
			i++
		}
		start := i
		for i < v.len && v[i] != `=` && v[i] != `;` {
			i++
		}
		key := v[start..i].trim_space().to_lower()
		if i >= v.len || v[i] != `=` {
			continue
		}
		i++
		mut val := []u8{}
		if i < v.len && v[i] == `"` {
			i++
			for i < v.len && v[i] != `"` {
				if v[i] == `\\` && i + 1 < v.len {
					i++
				}
				val << v[i]
				i++
			}
			i++
		} else {
			for i < v.len && v[i] != `;` {
				val << v[i]
				i++
			}
		}
		if key != '' {
			m[key] = val.bytestr().trim_space()
		}
	}
	return m
}

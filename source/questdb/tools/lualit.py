"""lualit: read Lua data files (table literals and simple call trees) into Python.

No Lua runtime needed. Handles what addon data files use:
  tables {..}, [key]=v, name=v, strings ('..', "..", [[..]]), numbers, true/false/nil,
  unary minus, calls like  q(123,{...})  or  _.asset("x"),  dotted names,
  and string concatenation with  ..  (joined when both sides are strings).
Inline  function(...) ... end  bodies are skipped and read as the marker FUNC.

Tables come back as:
  list  when they hold only positional values (or only keys 1..n),
  dict  otherwise (positional values keyed 1, 2, 3, ...).
Calls come back as Call(name, args).
"""
import re

FUNC = '<function>'


class Call:
	__slots__ = ('name', 'args')

	def __init__(self, name, args):
		self.name, self.args = name, args

	def __repr__(self):
		return f'Call({self.name!r}, {self.args!r})'


class Name(str):
	"""A bare or dotted identifier used as a value (e.g. _.OnTooltipDB.X)."""


_TOKEN = re.compile(r'''
	(?P<ws>\s+|--\[(?P<eq1>=*)\[.*?\](?P=eq1)\]|--[^\n]*)
	|(?P<lstr>\[(?P<eq2>=*)\[(?P<lbody>.*?)\](?P=eq2)\])
	|(?P<str>"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*')
	|(?P<num>0[xX][0-9a-fA-F]+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)
	|(?P<name>[A-Za-z_][A-Za-z_0-9]*)
	|(?P<op>\.\.\.|\.\.|==|~=|<=|>=|[{}\[\]()=,;.:+\-*/%^#<>])
''', re.S | re.X)

_ESC = {'n': '\n', 't': '\t', 'r': '\r', 'a': '\a', 'b': '\b', 'f': '\f', 'v': '\v',
        '\\': '\\', '"': '"', "'": "'", '\n': '\n'}


def _unescape(s):
	out, i = [], 0
	while i < len(s):
		c = s[i]
		if c != '\\':
			out.append(c); i += 1; continue
		i += 1
		c = s[i]
		if c in _ESC:
			out.append(_ESC[c]); i += 1
		elif c.isdigit():
			m = re.match(r'\d{1,3}', s[i:])
			out.append(chr(int(m.group()))); i += len(m.group())
		elif c == 'x':
			out.append(chr(int(s[i + 1:i + 3], 16))); i += 3
		elif c == 'z':
			i += 1
			while i < len(s) and s[i].isspace():
				i += 1
		else:
			out.append(c); i += 1
	return ''.join(out)


def tokenize(text):
	toks = []
	pos, n = 0, len(text)
	if text.startswith('﻿'):
		pos = 1
	for m in _TOKEN.finditer(text, pos):
		if m.start() != pos:
			raise SyntaxError(f'bad character at {pos}: {text[pos:pos + 20]!r}')
		pos = m.end()
		kind = m.lastgroup
		if m.group('ws') is not None:
			continue
		if m.group('lstr') is not None:
			body = m.group('lbody')
			toks.append(('str', body[1:] if body.startswith('\n') else body))
		elif m.group('str') is not None:
			toks.append(('str', _unescape(m.group('str')[1:-1])))
		elif m.group('num') is not None:
			t = m.group('num')
			v = int(t, 16) if t[:2] in ('0x', '0X') else (float(t) if any(c in t for c in '.eE') else int(t))
			toks.append(('num', v))
		elif m.group('name') is not None:
			toks.append(('name', m.group('name')))
		else:
			toks.append(('op', m.group('op')))
	if pos != n:
		raise SyntaxError(f'bad character at {pos}: {text[pos:pos + 20]!r}')
	return toks


_OPENERS = {'function', 'if', 'do', 'while', 'for', 'repeat'}


class Parser:
	def __init__(self, toks):
		self.t, self.i = toks, 0

	def peek(self, k=0):
		j = self.i + k
		return self.t[j] if j < len(self.t) else ('eof', None)

	def take(self, kind=None, val=None):
		tok = self.peek()
		if (kind and tok[0] != kind) or (val is not None and tok[1] != val):
			raise SyntaxError(f'expected {kind} {val!r}, got {tok!r} at token {self.i}')
		self.i += 1
		return tok

	def skip_function(self):
		# at 'function': skip to its matching 'end' (while/for take a 'do' that has no own 'end')
		depth = 0
		while True:
			kind, v = self.take()
			if kind == 'eof':
				raise SyntaxError('unterminated function')
			if kind != 'name':
				continue
			if v in ('while', 'for'):
				depth += 1
				# consume up to and including the matching 'do'
				while self.peek() != ('name', 'do'):
					self.take()
				self.take()
			elif v in ('function', 'if', 'do'):
				depth += 1
			elif v == 'repeat':
				depth += 1
			elif v == 'end' or v == 'until':
				depth -= 1
				if depth == 0:
					return FUNC

	def expr(self):
		v = self.unary()
		while self.peek() == ('op', '..'):
			self.take()
			w = self.unary()
			v = (v + w) if isinstance(v, str) and isinstance(w, str) else Name('<concat>')
		return v

	def unary(self):
		if self.peek() == ('op', '-'):
			self.take()
			v = self.unary()
			return -v
		if self.peek() == ('name', 'not'):
			self.take()
			return not self.unary()
		return self.primary()

	def primary(self):
		kind, v = self.peek()
		if kind == 'num' or kind == 'str':
			self.take(); return v
		if kind == 'op' and v == '{':
			return self.table()
		if kind == 'op' and v == '(':
			self.take(); e = self.expr(); self.take('op', ')'); return e
		if kind == 'name':
			if v == 'true': self.take(); return True
			if v == 'false': self.take(); return False
			if v == 'nil': self.take(); return None
			if v == 'function': return self.skip_function()
			self.take()
			name = v
			while True:
				nk, nv = self.peek()
				if nk == 'op' and nv in ('.', ':') and self.peek(1)[0] == 'name':
					self.take(); name += nv + self.take('name')[1]
				elif nk == 'op' and nv == '[' and self.peek(1)[0] != 'op':
					# indexing like _.L["X"]; keep the key in the name
					self.take(); k = self.expr(); self.take('op', ']'); name += f'[{k!r}]'
				elif nk == 'op' and nv == '(':
					self.take(); args = []
					while self.peek() != ('op', ')'):
						args.append(self.expr())
						if self.peek() == ('op', ','):
							self.take()
					self.take('op', ')')
					return self._after_call(Call(name, args))
				elif nk == 'str' or (nk == 'op' and nv == '{'):
					return self._after_call(Call(name, [self.expr()]))
				else:
					return Name(name)
		raise SyntaxError(f'unexpected {kind} {v!r} at token {self.i}')

	def _after_call(self, c):
		# chained calls like f(a)(b) are rare in data; read them as a nested Call
		while self.peek() == ('op', '('):
			self.take(); args = []
			while self.peek() != ('op', ')'):
				args.append(self.expr())
				if self.peek() == ('op', ','):
					self.take()
			self.take('op', ')')
			c = Call('<chain>', [c] + args)
		return c

	def table(self):
		self.take('op', '{')
		pos, named, n = [], {}, 0
		while self.peek() != ('op', '}'):
			kind, v = self.peek()
			if kind == 'op' and v == '[':
				self.take(); k = self.expr(); self.take('op', ']'); self.take('op', '=')
				named[k] = self.expr()
			elif kind == 'name' and self.peek(1) == ('op', '='):
				self.take(); self.take('op', '=')
				named[v] = self.expr()
			else:
				pos.append(self.expr())
			if self.peek()[0] == 'op' and self.peek()[1] in (',', ';'):
				self.take()
		self.take('op', '}')
		if not named:
			return pos
		if not pos and all(type(k) is int for k in named) and sorted(named) == list(range(1, len(named) + 1)):
			return [named[k] for k in range(1, len(named) + 1)]  # {[1]=a,[2]=b} is a list too
		for i, p in enumerate(pos, 1):
			named[i] = p
		return named


def parse_expr_at(text, marker):
	"""Parse the single expression that follows the first match of regex `marker`."""
	m = re.search(marker, text)
	if not m:
		raise KeyError(marker)
	p = Parser(tokenize(text[m.end():]))
	return p.expr()


def parse_assignments(text):
	"""Read a file of top-level  target = expr  statements (target like a.b["c"]).
	Returns {target_string: value}. Other statements (local x, y = ...) are skipped."""
	p = Parser(tokenize(text))
	out = {}
	while p.peek()[0] != 'eof':
		kind, v = p.peek()
		if kind == 'name' and v == 'local':
			# skip a local statement up to the next newline-free boundary: read names, '=', exprs
			p.take()
			if p.peek() == ('name', 'function'):
				p.skip_function(); continue
			while p.peek()[0] == 'name' or p.peek() == ('op', ','):
				p.take()
			if p.peek() == ('op', '='):
				p.take(); p.expr()
				while p.peek() == ('op', ','):
					p.take(); p.expr()
			continue
		if kind == 'name':
			target = p.primary()
			if p.peek() == ('op', '='):
				p.take()
				out[str(target)] = p.expr()
			continue
		p.take()
	return out

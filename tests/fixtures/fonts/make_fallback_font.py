#!/usr/bin/env python3
"""Writes fallback_test.ttf: a tiny TrueType font for tests/test_fonts.ae.

Five glyphs of plain shapes, 2048 units to the em (PT Sans has 1000, so a
fallback face's metrics are seen to be scaled): .notdef, 'A' as a solid
square (which the primary face must win), Greek alpha as a triangle, Omega
as a square ring (two contours, a hole), and U+4E2D as a cross. Each is
1024 units wide with an advance of 1200. Run with fontTools:

    python3 tests/fixtures/fonts/make_fallback_font.py
"""
import os
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen


def poly(pen, points):
    pen.moveTo(points[0])
    for p in points[1:]:
        pen.lineTo(p)
    pen.closePath()


def glyph(draw):
    pen = TTGlyphPen(None)
    draw(pen)
    return pen.glyph()


def notdef(pen):
    poly(pen, [(100, 0), (100, 1400), (900, 1400), (900, 0)])
    poly(pen, [(200, 100), (800, 100), (800, 1300), (200, 1300)])


def square(pen):
    poly(pen, [(88, 0), (88, 1024), (1112, 1024), (1112, 0)])


def triangle(pen):
    poly(pen, [(88, 0), (600, 1024), (1112, 0)])


def ring(pen):
    poly(pen, [(88, 0), (88, 1024), (1112, 1024), (1112, 0)])
    poly(pen, [(344, 256), (856, 256), (856, 768), (344, 768)])


def cross(pen):
    poly(pen, [(472, 0), (472, 384), (88, 384), (88, 640), (472, 640), (472, 1024), (728, 1024), (728, 640),
               (1112, 640), (1112, 384), (728, 384), (728, 0)])


names = [".notdef", "A", "alpha", "Omega", "uni4E2D"]
fb = FontBuilder(2048, isTTF=True)
fb.setupGlyphOrder(names)
fb.setupCharacterMap({0x41: "A", 0x3B1: "alpha", 0x3A9: "Omega", 0x4E2D: "uni4E2D"})
fb.setupGlyf({".notdef": glyph(notdef), "A": glyph(square), "alpha": glyph(triangle),
              "Omega": glyph(ring), "uni4E2D": glyph(cross)})
fb.setupHorizontalMetrics({n: (1200, 88) for n in names})
fb.setupHorizontalHeader(ascent=1800, descent=-400)
fb.setupNameTable({"familyName": "AE3D Fallback Test", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=1800, sTypoDescender=-400, usWinAscent=1800, usWinDescent=400)
fb.setupPost()
fb.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "fallback_test.ttf"))

import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import { describe, expect, it } from 'vitest';

const stylesheet = readFileSync(resolve(process.cwd(), 'src/assets/main.css'), 'utf8');

const GREEN_900 = 'oklch(0.393 0.095 152.535)';
const ORANGE_700 = 'oklch(0.553 0.195 38.402)';
const BLUE_700 = 'oklch(0.488 0.243 264.376)';

function rootToken(name: string): string | undefined {
  const rootBlock = stylesheet.match(/:root\s*\{([\s\S]*?)\}/)?.[1] ?? '';
  return rootBlock.match(new RegExp(`${name}:\\s*([^;]+);`))?.[1]?.trim();
}

describe('theme tokens', () => {
  it('uses green-900 for the primary color', () => {
    expect(rootToken('--primary')).toBe(GREEN_900);
  });

  it('keeps the focus ring in sync with the primary color', () => {
    expect(rootToken('--ring')).toBe(GREEN_900);
  });

  it('keeps the primary foreground near-white', () => {
    expect(rootToken('--primary-foreground')).toBe('oklch(0.985 0 0)');
  });

  it('keeps the reference-dimension blue untouched', () => {
    expect(rootToken('--dimension-reference')).toBe(BLUE_700);
  });

  it('no longer contains the orange-700 brand value', () => {
    expect(stylesheet).not.toContain(ORANGE_700);
  });
});

import { describe, expect, it } from 'vitest';
import { UNITE_APPS, appBrand } from '@collabiz/types';
import { appFamily, inkOn } from '../components/AppSite';
import { VENTURE_PHOTO } from '../lib/photos';

describe('Unite Apps — individual page designs', () => {
  it('gives every Unite App a design family, brand colours and its own photo', () => {
    for (const slug of UNITE_APPS) {
      expect(appFamily(slug), slug).not.toBeNull();
      expect(appBrand(slug)?.accent?.length, slug).toBe(2);
      expect(VENTURE_PHOTO[slug], slug).toBeTruthy();
    }
  });
  it('keeps businesses that are not apps on the standard page', () => {
    expect(appFamily('unite-cement')).toBeNull();
    expect(appFamily('unite-powertek')).toBeNull();
  });
  it('picks readable text on brand colours', () => {
    expect(inkOn('#0B3D91')).toBe('#ffffff');
    expect(inkOn('#FBBF24')).toBe('#111827');
    expect(inkOn('not-a-colour')).toBe('#ffffff');
  });
});

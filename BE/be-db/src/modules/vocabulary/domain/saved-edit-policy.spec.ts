import { prepareSavedEdit } from './saved-edit-policy';

describe('C4.4 saved vocabulary edit policy', () => {
  const current = {
    term: 'cup', meaningVi: 'cốc', exampleTarget: 'A cup.', exampleVi: 'Một cái cốc.',
    readingText: '/kʌp/', readingKind: 'IPA' as const, contentVersion: 1, audioContentVersion: 1,
  };

  it('keeps a normalized no-op from changing mastery or audio', () => {
    expect(prepareSavedEdit('EN', current, { meaningVi: '  cốc  ' })).toMatchObject({ changed: false, materialChanged: false, content: current });
  });

  it('treats changed learning text as material and drops stale reading/audio', () => {
    expect(prepareSavedEdit('EN', current, { term: 'mug' })).toMatchObject({
      changed: true, materialChanged: true,
      content: { term: 'mug', contentVersion: 2, readingText: undefined, readingKind: undefined, audioContentVersion: undefined },
    });
  });
});

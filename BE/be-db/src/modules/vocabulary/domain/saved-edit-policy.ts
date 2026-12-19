import type { LearningLanguage } from '../../learning-environment/environment.service';
import { applyDraftEdit, type DraftEdit } from './draft-policy';
import { validateVocabularyContent, type VocabularyContent } from './vocabulary-content';

export interface PreparedSavedEdit { content: VocabularyContent; changed: boolean; materialChanged: boolean; }

const contentFields = ['term','meaningVi','exampleTarget','exampleVi','readingText','readingKind','partOfSpeech'] as const;

export function prepareSavedEdit(language: LearningLanguage, current: VocabularyContent, edit: DraftEdit): PreparedSavedEdit {
  if (edit.partOfSpeech !== undefined) throw new Error('CONTENT_INVALID');
  const normalized = Object.fromEntries(Object.entries(edit).filter(([, value]) => value !== undefined).map(([key, value]) => [key, typeof value === 'string' ? value.normalize('NFC').trim() : value])) as DraftEdit;
  const normalizedCurrent = Object.fromEntries(contentFields.map((key) => [key, typeof current[key] === 'string' ? current[key].normalize('NFC').trim() : current[key]]));
  const changed = Object.entries(normalized).some(([key, value]) => value !== normalizedCurrent[key]);
  if (!changed) return { content: current, changed: false, materialChanged: false };
  const next = applyDraftEdit(current, normalized);
  if (validateVocabularyContent(language, next).length) throw new Error('CONTENT_INVALID');
  return { content: next, changed: true, materialChanged: true };
}

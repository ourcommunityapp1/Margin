// Every note the app knows. Only `published` ones are ever shown (see `shown` in notes.ts).
import type { Note } from './notes.ts';
import { PILOT_NOTES } from './content/notes/pilot.ts';
import { LIBRARY_NOTES } from './content/notes/library.ts';

export const ALL_NOTES: Note[] = [...PILOT_NOTES, ...LIBRARY_NOTES];

/**
 * Port of `documentation/examples/data/people/index.tsx`: the people (cards) shown by the board
 * examples. The avatars are upstream's raw SVGs (`images/raw`), loaded as asset URLs.
 */
const avatarUrls = import.meta.glob<string>('./images/*.svg', {
  eager: true,
  query: '?url',
  import: 'default',
});

export type Person = {
  userId: string;
  name: string;
  role: string;
  avatarUrl: string;
};

const avatarMap: Record<string, string> = Object.fromEntries(
  Object.entries(avatarUrls)
    .map(([path, url]) => [/\/([^/]+)\.svg$/.exec(path)![1]!, url] as const)
    .sort(([a], [b]) => a.localeCompare(b)),
);

const names: string[] = Object.keys(avatarMap);

const roles: string[] = [
  'Engineer',
  'Senior Engineer',
  'Principal Engineer',
  'Engineering Manager',
  'Designer',
  'Senior Designer',
  'Lead Designer',
  'Design Manager',
  'Content Designer',
  'Product Manager',
  'Program Manager',
];

let sharedLookupIndex: number = 0;

/**
 * Note: this does not use randomness so that it is stable for VR tests
 */
export function getPerson(): Person {
  sharedLookupIndex++;
  return getPersonFromPosition({ position: sharedLookupIndex });
}

export function getPersonFromPosition({ position }: { position: number }): Person {
  // use the next name
  const name = names[position % names.length]!;
  // use the next role
  const role = roles[position % roles.length]!;
  return {
    userId: `id:${position}`,
    name,
    role,
    avatarUrl: avatarMap[name]!,
  };
}

export function getPeopleFromPosition({ amount, startIndex }: { amount: number; startIndex: number }): Person[] {
  return Array.from({ length: amount }, () => getPersonFromPosition({ position: startIndex++ }));
}

export function getPeople({ amount }: { amount: number }): Person[] {
  return Array.from({ length: amount }, () => getPerson());
}

export type ColumnType = {
  title: string;
  columnId: string;
  items: Person[];
};
export type ColumnMap = { [columnId: string]: ColumnType };

export function getData({ columnCount, itemsPerColumn }: { columnCount: number; itemsPerColumn: number }): {
  columnMap: ColumnMap;
  orderedColumnIds: string[];
  lastOperation: null;
} {
  const columnMap: ColumnMap = {};

  for (let i = 0; i < columnCount; i++) {
    const column: ColumnType = {
      title: `Column ${i}`,
      columnId: `column-${i}`,
      items: getPeople({ amount: itemsPerColumn }),
    };
    columnMap[column.columnId] = column;
  }
  const orderedColumnIds = Object.keys(columnMap);

  return {
    columnMap,
    orderedColumnIds,
    lastOperation: null,
  };
}

export function getBasicData(): { columnMap: ColumnMap; orderedColumnIds: string[] } {
  const columnMap: ColumnMap = {
    confluence: {
      title: 'Confluence',
      columnId: 'confluence',
      items: getPeople({ amount: 10 }),
    },
    jira: {
      title: 'Jira',
      columnId: 'jira',
      items: getPeople({ amount: 10 }),
    },
    trello: {
      title: 'Trello',
      columnId: 'trello',
      items: getPeople({ amount: 10 }),
    },
  };

  const orderedColumnIds = ['confluence', 'jira', 'trello'];

  return {
    columnMap,
    orderedColumnIds,
  };
}

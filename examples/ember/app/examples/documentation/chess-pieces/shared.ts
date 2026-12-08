/**
 * Chess logic shared by the chess example (`documentation/examples/chess.tsx`) and the tutorial
 * steps (`documentation/examples/pieces/getting-started/*`), as upstream defines it in each file.
 */
export type Coord = [number, number];

export type PieceType = 'king' | 'pawn';

export type PieceRecord = {
  type: PieceType;
  location: Coord;
};

export function isCoord(token: unknown): token is Coord {
  return Array.isArray(token) && token.length === 2 && token.every((val) => typeof val === 'number');
}

const pieceTypes: PieceType[] = ['king', 'pawn'];

export function isPieceType(value: unknown): value is PieceType {
  return typeof value === 'string' && pieceTypes.includes(value as PieceType);
}

export function isEqualCoord(c1: Coord, c2: Coord): boolean {
  return c1[0] === c2[0] && c1[1] === c2[1];
}

export function canMove(start: Coord, destination: Coord, pieceType: PieceType, pieces: PieceRecord[]): boolean {
  const rowDist = Math.abs(start[0] - destination[0]);
  const colDist = Math.abs(start[1] - destination[1]);

  if (pieces.find((piece) => isEqualCoord(piece.location, destination))) {
    return false;
  }

  switch (pieceType) {
    case 'king':
      return [0, 1].includes(rowDist) && [0, 1].includes(colDist);
    case 'pawn':
      return colDist === 0 && start[0] - destination[0] === -1;
    default:
      return false;
  }
}

/** The images live in `examples/ember/public/icons/` (upstream: `documentation/examples/icons/`). */
export const icon = (file: string): string => `${import.meta.env.BASE_URL}icons/${file}`;

export const pieceImages: Record<PieceType, { image: string; alt: string }> = {
  king: { image: icon('king.png'), alt: 'King' },
  pawn: { image: icon('pawn.png'), alt: 'Pawn' },
};

export type SquareInfo = { location: Coord; piece: PieceRecord | undefined; isDark: boolean; key: string };

/** The 64 squares of the board, row by row, with the piece (if any) on each. */
export function getSquares(pieces: PieceRecord[]): SquareInfo[] {
  const squares: SquareInfo[] = [];
  for (let row = 0; row < 8; row++) {
    for (let col = 0; col < 8; col++) {
      const location: Coord = [row, col];
      const piece = pieces.find((p) => isEqualCoord(p.location, location));
      squares.push({ location, piece, isDark: (row + col) % 2 === 1, key: `${row}-${col}` });
    }
  }
  return squares;
}

/** The pieces the tutorial's boards start with. */
export const tutorialPieces: PieceRecord[] = [
  { type: 'king', location: [3, 2] },
  { type: 'pawn', location: [1, 6] },
];

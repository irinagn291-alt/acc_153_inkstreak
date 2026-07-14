import Foundation

struct InkStreakSlidingPuzzleEngine: Sendable, Equatable {
    let gridSize: Int
    private(set) var board: [Int]

    init(gridSize: Int = 3, shuffleMoves: Int = 80) {
        self.gridSize = gridSize
        let solved = Array(0..<gridSize * gridSize)
        board = solved
        for _ in 0..<shuffleMoves {
            guard let index = movableIndices().randomElement() else { continue }
            swap(index, emptyIndex)
        }
        if board == solved, solved.count >= 2 {
            swap(solved.count - 2, emptyIndex)
        }
    }

    var gridCount: Int { gridSize * gridSize }
    var blankTile: Int { gridCount - 1 }
    var emptyIndex: Int { board.firstIndex(of: blankTile) ?? gridCount - 1 }
    var isSolved: Bool { board == Array(0..<gridCount) }

    mutating func move(_ index: Int) -> Bool {
        guard isAdjacentToEmpty(index), board[index] != blankTile else { return false }
        swap(index, emptyIndex)
        return true
    }

    func tile(at position: Int) -> Int { board[position] }

    func sourceRowCol(for tile: Int) -> (row: Int, col: Int) {
        (tile / gridSize, tile % gridSize)
    }

    private func isAdjacentToEmpty(_ index: Int) -> Bool {
        let emptyRow = emptyIndex / gridSize
        let emptyCol = emptyIndex % gridSize
        let row = index / gridSize
        let col = index % gridSize
        return abs(emptyRow - row) + abs(emptyCol - col) == 1
    }

    private func movableIndices() -> [Int] {
        board.indices.filter { board[$0] != blankTile && isAdjacentToEmpty($0) }
    }

    private mutating func swap(_ lhs: Int, _ rhs: Int) {
        board.swapAt(lhs, rhs)
    }
}

# SAT_solver-SML
A functional implementation of the DPLL (Davis-Putnam-Logemann-Loveland) algorithm for solving Boolean Satisfiability problems.

## Prerequisites
* SML/NJ (Standard ML of New Jersey) installed on your system.

## Usage
1. Prepare an input file named `input.cnf` in the DIMACS format.
2. Place `input.cnf` in the same directory as your source code file (e.g., `satSolver.sml`).
3. Run the solver using the following command in your terminal:
   
   sml satSolver.sml

4. Check the generated `solution.cnf` file for the results.

## Input Format (DIMACS)
The solver reads files where:
- `c` starts a comment line.
- `p cnf [vars] [clauses]` is the header.
- Integers represent literals (e.g., `1` is x1, `-1` is NOT x1).
- `0` marks the end of a clause.

## Output Format
The results are written to `solution.cnf`:

### SATISFIABLE
s SATISFIABLE
v1=TRUE v2=FALSE v3=TRUE ...

### UNSATISFIABLE
s UNSATISFIABLE

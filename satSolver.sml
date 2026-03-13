(*

This is a simple implementation of a SAT solver in Standard ML.

*)
(* definitions and datatypes *)
datatype polarity = TRUE | FALSE;
datatype assignmentValue = T_VAL | F_VAL | U_VAL;
datatype clauseSatisfactory = SAT | UNSAT | UNDECIDED;

type literal = polarity * int;
type clause = literal list;
type formula = clause list;
type assignment = (int * assignmentValue) list;

(* preprocessing *)
local
  fun processClause [] result = (result, UNDECIDED)
    | processClause (literal::rest) result =
        let
          val (pol, var) = literal
          fun findResult [] = NONE
            | findResult ((currPol, currVar)::rest) =
                if currVar = var then SOME currPol else findResult rest
          val res = findResult result
        in
          case res of
               NONE => processClause rest ((pol, var)::result)
             | SOME currPol => 
                case (pol, currPol) of
                     (TRUE, TRUE) => processClause rest result
                   | (FALSE, FALSE) => processClause rest result
                   | _ => ([], SAT)
        end
in
  fun preProcessFormula [] result = (result, UNDECIDED)
    | preProcessFormula (clause::rest) result =
        let
          val (newClause, dec) = processClause clause []
        in
          case dec of
               SAT => preProcessFormula rest result
             | UNDECIDED => preProcessFormula rest (newClause::result)
             | UNSAT => ([], UNSAT)
        end
end

(* evaluators *)
fun evalLiteral _ [] = U_VAL
  | evalLiteral (pol, var) ((v, aPol)::rest) =
      if var = v then
        case (pol, aPol) of
             (TRUE, T_VAL) => T_VAL
           | (FALSE, F_VAL) => T_VAL
           | (TRUE, F_VAL) => F_VAL
           | (FALSE, T_VAL) => F_VAL
           | (_, U_VAL) => U_VAL
      else evalLiteral (pol, var) rest;

local
  fun evalClauseAux [] _ false = UNSAT
    | evalClauseAux [] _ true = UNDECIDED
    | evalClauseAux (curr::rest) assignment undecided =
        case evalLiteral curr assignment of
             T_VAL => SAT
           | F_VAL => evalClauseAux rest assignment undecided
           | U_VAL => evalClauseAux rest assignment true
in
  fun evalClause clause assignment = evalClauseAux clause assignment false
end

fun evalFormula [] _ false = SAT
  | evalFormula [] _ true = UNDECIDED
  | evalFormula (clause::rest) assignment undecided =
    case evalClause clause assignment of
         SAT => evalFormula rest assignment undecided
       | UNSAT => UNSAT
       | UNDECIDED => evalFormula rest assignment true

(* solving logic *)
local
  fun midProcessClause _ [] result = (result, UNDECIDED)
    | midProcessClause (var, pol) ((lPol, lVar)::rest) result =
        if var = lVar then
          case (pol, lPol) of
               (TRUE, TRUE) => ([], SAT)
             | (FALSE, FALSE) => ([], SAT)
             | _ => midProcessClause (var, pol) rest result
        else midProcessClause (var, pol) rest ((lPol, lVar)::result)

  fun midProcessFormula _ [] newFormula = newFormula
    | midProcessFormula (var, pol) (clause::rest) newFormula =
        let
          val (newClause, dec) = midProcessClause (var, pol) clause []
        in
          case dec of
               SAT => midProcessFormula (var, pol) rest newFormula
             | _ => midProcessFormula (var, pol) rest (newClause::newFormula)
        end

  fun isUnit [(_, var)] = SOME var
    | isUnit _ = NONE

  fun findUnit [] = NONE
    | findUnit (clause::rest) =
        case isUnit clause of
             SOME var => SOME var
           | NONE => findUnit rest

  fun pickStart [] = NONE
    | pickStart (clause::_) = 
        case clause of
             ((_, var)::_) => SOME var
           | [] => NONE

  fun pickNextVariable formula =
      case findUnit formula of
           SOME var => SOME var
         | NONE => pickStart formula

  fun ddpl formula assignment =
      case evalFormula formula assignment false of
           SAT => SOME assignment
         | UNSAT => NONE
         | UNDECIDED => 
            let
              val varChosen = pickNextVariable formula
            in
              case varChosen of
                   NONE => NONE
                 | SOME var => 
                    let
                      val bodyTrue = midProcessFormula (var, TRUE) formula []
                      val assignTrue = (var, T_VAL)::assignment
                    in
                      case ddpl bodyTrue assignTrue of
                           SOME res => SOME res
                         | NONE => 
                            let
                              val bodyFalse = midProcessFormula (var, FALSE) formula []
                              val assignFalse = (var, F_VAL)::assignment
                            in
                              ddpl bodyFalse assignFalse
                            end
                    end
            end
in
  fun solve formula =
      let
        val (preProcessedFormula, dec) = preProcessFormula formula []
      in
        case dec of
             UNSAT => NONE
           | _ => ddpl preProcessedFormula []
      end
end

(* parser *)
fun parseFile filename =
    let
        val ins = TextIO.openIn filename
        val content = TextIO.inputAll ins
        val _ = TextIO.closeIn ins
        
        val lines = String.fields (fn c => c = #"\n" orelse c = #"\r") content
        fun isCommentOrHeader s =
            case String.tokens Char.isSpace s of
                [] => true (* It's just whitespace *)
              | (firstToken::_) => 
                    let val c = String.sub(firstToken, 0)
                    in c = #"c" orelse c = #"p" end

        val dataLines = List.filter (fn l => not (isCommentOrHeader l)) lines
        
        val tokens = String.tokens Char.isSpace (String.concatWith " " dataLines)

        fun toInt s = case Int.fromString s of SOME i => i | NONE => 0
        val ints = List.map toInt tokens

        fun build [] _ all = all
          | build (0::rest) curr all = 
                if null curr then build rest [] all 
                else build rest [] (List.rev curr :: all)
          | build (i::rest) curr all =
                let val lit = if i > 0 then (TRUE, i) else (FALSE, abs i)
                in build rest (lit::curr) all end
    in
        List.rev (build ints [] [])
    end

(* printer *)
fun printSolution (filename, NONE) =
    let
        val outs = TextIO.openOut filename
    in
        TextIO.output(outs, "s UNSATISFIABLE\n");
        TextIO.closeOut outs
    end
  | printSolution (filename, SOME assign) =
    let
        val outs = TextIO.openOut filename
        val sortedAssign = ListMergeSort.sort 
            (fn ((v1, _), (v2, _)) => v1 > v2) assign

        fun valToString T_VAL = "TRUE"
          | valToString F_VAL = "FALSE"
          | valToString U_VAL = "UNDEFINED"

        fun formatEntry (var, value) = 
            "v" ^ Int.toString var ^ "=" ^ valToString value

        fun writeAssignments [] = ""
          | writeAssignments (a::rest) = formatEntry a ^ " " ^ writeAssignments rest
    in
        TextIO.output(outs, "s SATISFIABLE\n");
        TextIO.output(outs, writeAssignments sortedAssign ^ "\n");
        TextIO.closeOut outs
    end

val _ = let
    val formula = parseFile "input.cnf"
    val result = solve formula
in
    printSolution ("solution.cnf", result);
    OS.Process.exit(OS.Process.success)
end
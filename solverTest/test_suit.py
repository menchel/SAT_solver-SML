import subprocess
import os
import random
import shutil

# --- 1. Setup Logging Folder ---
LOG_DIR = "logs"
if os.path.exists(LOG_DIR):
    shutil.rmtree(LOG_DIR)  # Clear old logs
os.makedirs(LOG_DIR)

# --- 2. Test Cases (1-100) ---
tests = [
    ("p cnf 1 1\n1 0", "s SATISFIABLE"),
    ("p cnf 1 1\n-1 0", "s SATISFIABLE"),
    ("p cnf 1 2\n1 0\n-1 0", "s UNSATISFIABLE"),
    ("p cnf 2 1\n1 2 0", "s SATISFIABLE"),
    ("p cnf 2 2\n1 0\n2 0", "s SATISFIABLE"),
    ("p cnf 2 2\n-1 2 0\n1 0", "s SATISFIABLE"), 
    ("p cnf 2 2\n-1 2 0\n1 0\n-2 0", "s UNSATISFIABLE"), 
    ("p cnf 3 3\n-1 2 0\n-2 3 0\n1 0", "s SATISFIABLE"), 
    ("p cnf 3 4\n-1 2 0\n-2 3 0\n1 0\n-3 0", "s UNSATISFIABLE"), 
    ("p cnf 3 2\n1 2 3 0\n-1 -2 -3 0", "s SATISFIABLE"),
    ("p cnf 2 3\n1 2 0\n-1 0\n2 0", "s SATISFIABLE"),
    ("p cnf 3 3\n1 0\n-1 2 0\n-2 3 0", "s SATISFIABLE"),
    ("p cnf 2 2\n-1 -2 0\n1 0", "s SATISFIABLE"),
    ("p cnf 2 3\n-1 -2 0\n1 0\n2 0", "s UNSATISFIABLE"),
    ("p cnf 4 4\n1 0\n2 0\n3 0\n-1 -2 -3 4 0", "s SATISFIABLE"),
    ("p cnf 2 3\n1 2 0\n-1 0\n-2 0", "s UNSATISFIABLE"),
    ("p cnf 3 4\n1 2 0\n2 3 0\n-1 -2 0\n-2 -3 0", "s SATISFIABLE"), 
    ("p cnf 3 5\n1 2 0\n-1 0\n-2 0\n3 0\n-3 0", "s UNSATISFIABLE"),
    ("p cnf 3 3\n-1 2 0\n-2 3 0\n-3 1 0", "s SATISFIABLE"), 
    ("p cnf 2 4\n1 2 0\n1 -2 0\n-1 2 0\n-1 -2 0", "s UNSATISFIABLE"), 
    ("p cnf 3 4\n1 2 0\n1 -2 0\n-1 3 0\n-1 -3 0", "s UNSATISFIABLE"),
    ("p cnf 1 1\n0", "s SATISFIABLE"), 
    ("p cnf 4 5\n1 2 3 4 0\n-1 0\n-2 0\n-3 0\n-4 0", "s UNSATISFIABLE"),
    ("p cnf 5 5\n1 2 0\n2 3 0\n3 4 0\n4 5 0\n-5 0", "s SATISFIABLE"),
    ("p cnf 6 1\n1 2 3 4 5 6 0", "s SATISFIABLE")
]

# Chains (26-50)
for i in range(5, 30):
    clause_list = [f"-{j} {j+1} 0" for j in range(1, i)]
    clause_list.append(f"-{i} 1 0")
    clause_list.append("1 0\n-1 0")
    tests.append((f"p cnf {i} {len(clause_list)}\n" + "\n".join(clause_list), "s UNSATISFIABLE"))

# Combs (51-75)
for i in range(10, 35):
    clause_list = [f"{j} {j+1} 0" for j in range(1, i, 2)]
    tests.append((f"p cnf {i} {len(clause_list)}\n" + "\n".join(clause_list), "s SATISFIABLE"))

# Chaos Stress Tests (76-100)
for i in range(76, 101):
    num_vars = random.randint(8, 18)
    solution = [random.choice([j, -j]) for j in range(1, num_vars + 1)]
    clauses = [" ".join(map(str, sorted([random.choice(solution)] + [random.choice([v for v in range(-num_vars, num_vars+1) if v != 0]) for _ in range(2)]))) + " 0" for _ in range(num_vars * 3)]
    tests.append((f"p cnf {num_vars} {len(clauses)}\n" + "\n".join(clauses), "s SATISFIABLE"))

# --- 3. Run Logic ---
def run_test(cnf_content, expected, test_id):
    with open("input.cnf", "w") as f:
        f.write(cnf_content)
    try:
        subprocess.run(["sml", "satSolver.sml"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception: return False, "SML_EXEC_ERROR"
    
    if not os.path.exists("solution.cnf"): return False, "NO_OUTPUT_FILE"
    
    with open("solution.cnf", "r") as f:
        line = f.readline().strip()
    
    success = (line == expected)
    if not success:
        # LOG THE FAILURE
        log_path = os.path.join(LOG_DIR, f"fail_test_{test_id}.cnf")
        with open(log_path, "w") as f:
            f.write(f"c Expected: {expected}\nc Got: {line}\n")
            f.write(cnf_content)
            
    return success, line

passed = 0
summary_lines = []
print(f"Running 100 tests... Logs will be in /{LOG_DIR}")
print("-" * 30)

for i, (content, expected) in enumerate(tests):
    test_id = i + 1
    success, got = run_test(content, expected, test_id)
    
    if success:
        passed += 1
        res_str = "PASS"
    else:
        res_str = f"FAIL (Check {LOG_DIR}/fail_test_{test_id}.cnf)"
    
    summary_lines.append(f"Test #{test_id}: {res_str}")
    if test_id % 10 == 0:
        print(f"Progress: {test_id}/100 tests completed...")

# Save Summary
with open("test_summary.txt", "w") as f:
    f.write(f"FINAL SCORE: {passed}/100\n" + "="*20 + "\n" + "\n".join(summary_lines))

print("-" * 30)
print(f"DONE! Score: {passed}/100")
if passed < 100:
    print(f"Check the '{LOG_DIR}' folder to debug the failures.")
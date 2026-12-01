import gurobipy as gp
import numpy as np

from data import D, Q, C

m = gp.Model("VRP")

n, _ = C.shape
K, = Q.shape

x = m.addMVar((n, n, K), vtype=gp.GRB.BINARY, name="x")
y = m.addMVar((n, K), vtype=gp.GRB.BINARY, name="y")
u = m.addMVar((n, K), lb=0, ub=Q.max(), name="u")

# no self-loops
for i in range(n):
    x[i, i, :].ub = 0

# objective: sum_ijk c_ij * x_ijk
m.setObjective((C[:, :, None] * x).sum(), gp.GRB.MINIMIZE)

# sum_k y_ik = 1            for i in V \ {0}
m.addConstr(y[1:, :].sum(axis=1) == 1, name="assign")

# sum_k y_0k = K
m.addConstr(y[0].sum() == K, name="depot")

# sum_j x_ijk = sum_j x_jik = y_ik
m.addConstr(x.sum(1) == y, name="out_flow")
m.addConstr(x.sum(0) == y, name="in_flow")

# MTZ / load, per vehicle capacity Q_k
Qk = Q[None, None, :]
m.addConstr(
    u[1:, None, :] - u[None, 1:, :] + Qk * x[1:, 1:, :] <= Qk - D[None, 1:, None],
    name="mtz",
)

# load bounds: d_i <= u_ik <= Q_k
m.addConstr(u[1:, :] >= D[1:, None], name="u_lb")
m.addConstr(u[1:, :] <= Q[None, :], name="u_ub")

m.optimize()

X = np.round(x.X).astype(int)
print(f"Total cost: {m.ObjVal:g}")
for k in range(K):
    if X[0, :, k].sum() == 0:
        continue
    route, i = [0], 0
    while True:
        j = int(np.argmax(X[i, :, k]))
        route.append(j)
        if j == 0:
            break
        i = j
    load = D[route].sum()
    cost = sum(C[a, b] for a, b in zip(route, route[1:]))
    print(f"Vehicle {k}: {' -> '.join(map(str, route))}  load {load}/{Q[k]}  cost {cost}")
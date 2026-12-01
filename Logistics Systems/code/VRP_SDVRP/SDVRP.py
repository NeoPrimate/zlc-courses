import gurobipy as gp
import numpy as np

from data import D, Q, C

m = gp.Model("VRP")

n, _ = C.shape
K, = Q.shape
c = n - 1

x = m.addMVar((n, n, K), vtype=gp.GRB.BINARY, name="x")
y = m.addMVar((n, K), vtype=gp.GRB.BINARY, name="y")
u = m.addMVar((n, K), lb=0, ub=Q.max(), name="u")
w = m.addMVar((c, K), lb=0, name="w")

# no self-loops
for i in range(n):
    x[i, i, :].ub = 0

# objective: sum_ijk c_ij * x_ijk
m.setObjective((C[:, :, None] * x).sum(), gp.GRB.MINIMIZE)

# sum_j x_ijk = sum_j x_jik = y_ik      forall i in N, k = 1, ..., K
m.addConstr(x.sum(1) == y, name="out_flow")
m.addConstr(x.sum(0) == y, name="in_flow")

# u_ik - u_jk + N x_ijk <= N - 1        forall i, j in C, i eq.not j, k - 1, ..., K
m.addConstr(u[1:, None, :] - u[None, 1:, :] + n * x[1:, 1:, :] <= n - 1, name="")

#w_ik <= d_i y_ik       forall i in C, k = 1, ..., K
m.addConstr(w <= D[1:] * y[1:, :], name="")

# sum_(k in K) w_ik = d_i      forall i in C
m.addConstr(w.sum(axis=1) == D[1:], name="")

# sum_(i in C) w_ik <= Q_k      forall k in K
m.addConstr(w.sum(axis=0) <= Q, name="")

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
    W = w.X
    load = W[:, k].sum()
    cost = sum(C[a, b] for a, b in zip(route, route[1:]))
    print(f"Vehicle {k}: {' -> '.join(map(str, route))}  load {load}/{Q[k]}  cost {cost}")
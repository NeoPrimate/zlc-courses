import random
import simpy

# Variables
inventory_level = 60
little_s = 20
big_S = 40
total_ordering_cost = 0
setup_cost = 32
incremental_cost = 3
unit_holding_cost = 1
unit_shortage_cost = 5
days_to_end = 119.9999

# Areas under the curve for the time-persistent stats
holding_area = 0
shortage_area = 0
last_change = 0


def set_inventory(env, new_level):
    global inventory_level, holding_area, shortage_area, last_change
    dt = env.now - last_change
    holding_area += max(inventory_level, 0) * dt
    shortage_area += max(-inventory_level, 0) * dt
    last_change = env.now
    inventory_level = new_level


def demand_size():
    u = random.random()
    if u < 0.167:
        return 1
    if u < 0.5:
        return 2
    if u < 0.833:
        return 3
    return 4


def customer_arrival(env):
    while True:
        yield env.timeout(random.expovariate(1 / 0.1))  # EXPO(0.1)
        set_inventory(env, inventory_level - demand_size())


def inventory_evaluator(env):
    while True:
        env.process(evaluator(env))
        yield env.timeout(1)  # Evaluation Interval


def evaluator(env):
    global total_ordering_cost
    if inventory_level < little_s:
        order_quantity = big_S - inventory_level
        total_ordering_cost += setup_cost + incremental_cost * order_quantity
        yield env.timeout(random.uniform(0.5, 1.0))
        set_inventory(env, inventory_level + order_quantity)


env = simpy.Environment()
env.process(customer_arrival(env))
env.process(inventory_evaluator(env))
env.run(until=days_to_end)
set_inventory(env, inventory_level)  # close out the areas at the end time

avg_ordering_cost = total_ordering_cost / days_to_end
holding_cost = unit_holding_cost * holding_area / days_to_end
shortage_cost = unit_shortage_cost * shortage_area / days_to_end

print("Avg Ordering Cost:", round(avg_ordering_cost, 2))
print("Holding Cost:     ", round(holding_cost, 2))
print("Shortage Cost:    ", round(shortage_cost, 2))
print("Avg Total Cost:   ", round(avg_ordering_cost + holding_cost + shortage_cost, 2))
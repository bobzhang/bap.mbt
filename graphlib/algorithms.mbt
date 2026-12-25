///|
fn[N : Hash + Eq, E] dfs_visit(
  adj : Map[N, Array[Edge[N, E]]],
  node : N,
  colors : Map[N, Int32],
  entered : Map[N, Int32],
  time : Ref[Int32],
  events : Array[(EdgeKind, Edge[N, E])],
) -> Unit {
  colors[node] = 1
  entered[node] = time.val
  time.val = time.val + 1
  for edge in adjacent_edges(adj, node) {
    match colors.get(edge.dst) {
      None => {
        events.push((Tree, edge))
        dfs_visit(adj, edge.dst, colors, entered, time, events)
      }
      Some(1) => events.push((Back, edge))
      Some(_) => {
        let src_entered = entered.get_or_default(edge.src, 0)
        let dst_entered = entered.get_or_default(edge.dst, 0)
        if src_entered < dst_entered {
          events.push((Forward, edge))
        } else {
          events.push((Cross, edge))
        }
      }
    }
  }
  colors[node] = 2
}

///|
fn[N, A] dfs_start_tree_identity(_node : N, state : A) -> A {
  state
}

///|
fn[N, A] dfs_node_identity(_index : Int32, _node : N, state : A) -> A {
  state
}

///|
fn[N, E, A] dfs_edge_identity(
  _kind : EdgeKind,
  _edge : Edge[N, E],
  state : A,
) -> A {
  state
}

///|
#derive(Debug)
struct DfsVisitor[N, E, A] {
  start_tree_value : (N, A) -> A
  enter_node_value : (Int32, N, A) -> A
  leave_node_value : (Int32, N, A) -> A
  enter_edge_value : (EdgeKind, Edge[N, E], A) -> A
  leave_edge_value : (EdgeKind, Edge[N, E], A) -> A
}

///|
pub extend DfsVisitor with Debug::{to_repr}

///|
#alias(new, pending_deprecated="Use `DfsVisitor(...)` instead")
pub fn[N, E, A] DfsVisitor::DfsVisitor(
  start_tree~ : (N, A) -> A = dfs_start_tree_identity,
  enter_node~ : (Int32, N, A) -> A = dfs_node_identity,
  leave_node~ : (Int32, N, A) -> A = dfs_node_identity,
  enter_edge~ : (EdgeKind, Edge[N, E], A) -> A = dfs_edge_identity,
  leave_edge~ : (EdgeKind, Edge[N, E], A) -> A = dfs_edge_identity,
) -> DfsVisitor[N, E, A] {
  {
    start_tree_value: start_tree,
    enter_node_value: enter_node,
    leave_node_value: leave_node,
    enter_edge_value: enter_edge,
    leave_edge_value: leave_edge,
  }
}

///|
pub fn[N, E, A] DfsVisitor::identity() -> DfsVisitor[N, E, A] {
  DfsVisitor::new()
}

///|
fn[N : Hash + Eq, E, A] depth_first_search_visit(
  adj : Map[N, Array[Edge[N, E]]],
  node : N,
  state : A,
  rev : Bool,
  colors : Map[N, Int32],
  entered : Map[N, Int32],
  nodes_left : Ref[Int32],
  next_pre : Ref[Int32],
  enter_node : (Int32, N, A) -> A,
  leave_node : (Int32, N, A) -> A,
  enter_edge : (EdgeKind, Edge[N, E], A) -> A,
  leave_edge : (EdgeKind, Edge[N, E], A) -> A,
) -> A {
  colors[node] = 1
  let pre = next_pre.val
  next_pre.val += 1
  entered[node] = pre
  let mut state = enter_node(pre, node, state)
  for edge in adjacent_edges(adj, node) {
    let adjacent = if rev { edge.src } else { edge.dst }
    let kind = match colors.get(adjacent) {
      None => Tree
      Some(1) => Back
      Some(_) =>
        if pre < entered.get_or_default(adjacent, 0) {
          Forward
        } else {
          Cross
        }
    }
    state = enter_edge(kind, edge, state)
    if kind is Tree {
      state = depth_first_search_visit(
        adj, adjacent, state, rev, colors, entered, nodes_left, next_pre, enter_node,
        leave_node, enter_edge, leave_edge,
      )
    }
    state = leave_edge(kind, edge, state)
  }
  colors[node] = 2
  nodes_left.val -= 1
  leave_node(nodes_left.val, node, state)
}

///|
pub fn[N : Hash + Eq, E, A] Graph::depth_first_search(
  self : Graph[N, E],
  init~ : A,
  rev~ : Bool = false,
  start~ : N? = None,
  start_tree~ : (N, A) -> A = dfs_start_tree_identity,
  enter_node~ : (Int32, N, A) -> A = dfs_node_identity,
  leave_node~ : (Int32, N, A) -> A = dfs_node_identity,
  enter_edge~ : (EdgeKind, Edge[N, E], A) -> A = dfs_edge_identity,
  leave_edge~ : (EdgeKind, Edge[N, E], A) -> A = dfs_edge_identity,
) -> A {
  let colors : Map[N, Int32] = Map([])
  let entered : Map[N, Int32] = Map([])
  let nodes_left = Ref::Ref(self.node_count())
  let next_pre = Ref::Ref(0)
  let adj = self.adjacency(rev)
  let mut state = init
  match start {
    Some(node) if self.has_node(node) => {
      state = start_tree(node, state)
      state = depth_first_search_visit(
        adj, node, state, rev, colors, entered, nodes_left, next_pre, enter_node,
        leave_node, enter_edge, leave_edge,
      )
    }
    _ => ()
  }
  for node in self.nodes {
    if !colors.contains(node) {
      state = start_tree(node, state)
      state = depth_first_search_visit(
        adj, node, state, rev, colors, entered, nodes_left, next_pre, enter_node,
        leave_node, enter_edge, leave_edge,
      )
    }
  }
  state
}

///|
pub fn[N : Hash + Eq, E, A] Graph::depth_first_visit(
  self : Graph[N, E],
  visitor : DfsVisitor[N, E, A],
  init~ : A,
  rev~ : Bool = false,
  start~ : N? = None,
) -> A {
  self.depth_first_search(
    init~,
    rev~,
    start~,
    start_tree=visitor.start_tree_value,
    enter_node=visitor.enter_node_value,
    leave_node=visitor.leave_node_value,
    enter_edge=visitor.enter_edge_value,
    leave_edge=visitor.leave_edge_value,
  )
}

///|
fn[N : Hash + Eq, E] postorder_visit(
  adj : Map[N, Array[Edge[N, E]]],
  node : N,
  seen : Set[N],
  order : Array[N],
  rev : Bool,
) -> Unit {
  if !seen.contains(node) {
    seen.insert(node)
    for edge in adjacent_edges(adj, node) {
      let adjacent = if rev { edge.src } else { edge.dst }
      postorder_visit(adj, adjacent, seen, order, rev)
    }
    order.push(node)
  }
}

///|
pub fn[N : Hash + Eq, E] Graph::dfs_edges(
  self : Graph[N, E],
  start : N,
) -> Array[(EdgeKind, Edge[N, E])] {
  let colors : Map[N, Int32] = Map([])
  let entered : Map[N, Int32] = Map([])
  let time = Ref::Ref(0)
  let events = []
  if self.has_node(start) {
    dfs_visit(self.adjacency(false), start, colors, entered, time, events)
  }
  events
}

///|
fn[N : Hash + Eq, E] dfs_numbering_visit(
  adj : Map[N, Array[Edge[N, E]]],
  node : N,
  colors : Map[N, Int32],
  time : Ref[Int32],
  next_pre : Ref[Int32],
  numbering : Map[N, DfsNodeInfo],
  leave_order : Array[N],
) -> Unit {
  colors[node] = 1
  let enter = time.val
  time.val += 1
  let pre = next_pre.val
  next_pre.val += 1
  numbering[node] = { enter, leave: -1, pre, rpost: -1, }
  for edge in adjacent_edges(adj, node) {
    if !colors.contains(edge.dst) {
      dfs_numbering_visit(
        adj,
        edge.dst,
        colors,
        time,
        next_pre,
        numbering,
        leave_order,
      )
    }
  }
  let leave = time.val
  time.val += 1
  match numbering.get(node) {
    Some(info) => numbering[node] = { ..info, leave, }
    None => ()
  }
  leave_order.push(node)
  colors[node] = 2
}

///|
pub fn[N : Hash + Eq, E] Graph::dfs_numbering(
  self : Graph[N, E],
  start : N,
) -> Map[N, DfsNodeInfo] {
  let colors : Map[N, Int32] = Map([])
  let numbering : Map[N, DfsNodeInfo] = Map([])
  let time = Ref::Ref(0)
  let next_pre = Ref::Ref(0)
  let leave_order : Array[N] = []
  if self.has_node(start) {
    dfs_numbering_visit(
      self.adjacency(false),
      start,
      colors,
      time,
      next_pre,
      numbering,
      leave_order,
    )
  }
  let rpo = leave_order.rev()
  for i, node in rpo {
    match numbering.get(node) {
      Some(info) => numbering[node] = { ..info, rpost: i, }
      None => ()
    }
  }
  numbering
}

///|
pub fn[N : Hash + Eq, E] Graph::reachable(
  self : Graph[N, E],
  start : N,
  rev~ : Bool = false,
) -> Set[N] {
  let seen : Set[N] = Set([])
  let order = []
  if self.has_node(start) {
    postorder_visit(self.adjacency(rev), start, seen, order, rev)
  }
  seen
}

///|
fn[N : Hash + Eq, E, A] fold_reachable_visit(
  adj : Map[N, Array[Edge[N, E]]],
  node : N,
  seen : Set[N],
  acc : A,
  rev : Bool,
  f : (A, N) -> A,
) -> A {
  if seen.contains(node) {
    acc
  } else {
    seen.insert(node)
    let mut next = f(acc, node)
    for edge in adjacent_edges(adj, node) {
      let adjacent = if rev { edge.src } else { edge.dst }
      next = fold_reachable_visit(adj, adjacent, seen, next, rev, f)
    }
    next
  }
}

///|
pub fn[N : Hash + Eq, E, A] Graph::fold_reachable(
  self : Graph[N, E],
  start : N,
  init : A,
  f : (A, N) -> A,
  rev~ : Bool = false,
) -> A {
  if self.has_node(start) {
    fold_reachable_visit(self.adjacency(rev), start, Set([]), init, rev, f)
  } else {
    init
  }
}

///|
pub fn[N : Hash + Eq, E] Graph::is_reachable(
  self : Graph[N, E],
  start : N,
  finish : N,
  rev~ : Bool = false,
) -> Bool {
  self.fold_reachable(
    start,
    false,
    (found, node) => found || node == finish,
    rev~,
  )
}

///|
pub fn[N : Hash + Eq, E] Graph::reverse_postorder(
  self : Graph[N, E],
  start : N,
  rev~ : Bool = false,
) -> Array[N] {
  self.postorder(start, rev~).rev()
}

///|
pub fn[N : Hash + Eq, E] Graph::postorder(
  self : Graph[N, E],
  start : N,
  rev~ : Bool = false,
) -> Array[N] {
  let seen : Set[N] = Set([])
  let order = []
  if self.has_node(start) {
    postorder_visit(self.adjacency(rev), start, seen, order, rev)
  }
  order
}

///|
pub fn[N : Hash + Eq, E] Graph::postorder_traverse(
  self : Graph[N, E],
  rev~ : Bool = false,
  start~ : N? = None,
) -> Array[N] {
  self.depth_first_search(init=([] : Array[N]), rev~, start~, leave_node=(
    _rpost,
    node,
    order,
  ) => {
    order.push(node)
    order
  })
}

///|
pub fn[N : Hash + Eq, E] Graph::reverse_postorder_traverse(
  self : Graph[N, E],
  rev~ : Bool = false,
  start~ : N? = None,
) -> Array[N] {
  self.postorder_traverse(rev~, start~).rev()
}

///|
priv struct ShortestPathItem[N, E] {
  total : Int32
  node : N
  path : Array[Edge[N, E]]
}

///|
fn[N, E] shortest_path_pop_min(
  queue : Array[ShortestPathItem[N, E]],
) -> ShortestPathItem[N, E]? {
  if queue.is_empty() {
    None
  } else {
    let mut best = 0
    for i in 1..<queue.length() {
      if queue[i].total < queue[best].total {
        best = i
      }
    }
    Some(queue.remove(best))
  }
}

///|
pub fn[N : Hash + Eq, E] Graph::shortest_path(
  self : Graph[N, E],
  start : N,
  finish : N,
  weight~ : (Edge[N, E]) -> Int32 = _ => 1,
  rev~ : Bool = false,
) -> GraphPath[Edge[N, E]]? {
  let visited : Set[N] = Set([])
  let distances : Map[N, Int32] = Map([])
  let queue : Array[ShortestPathItem[N, E]] = [
    { total: 0, node: start, path: [], },
  ]
  distances[start] = 0
  let adj = self.adjacency(rev)
  let mut result : GraphPath[Edge[N, E]]? = None
  while result is None && !queue.is_empty() {
    match shortest_path_pop_min(queue) {
      Some(item) =>
        if !visited.contains(item.node) {
          if item.node == finish {
            result = Some(GraphPath::new(item.path, weight=item.total))
          } else {
            visited.insert(item.node)
            for edge in adjacent_edges(adj, item.node) {
              let next = if rev { edge.src } else { edge.dst }
              if !visited.contains(next) {
                let total = item.total + weight(edge)
                let keep = match distances.get(next) {
                  Some(old) => old < total
                  None => false
                }
                if !keep {
                  distances[next] = total
                  let path = item.path.copy()
                  path.push(edge)
                  queue.push({ total, node: next, path, })
                }
              }
            }
          }
        }
      None => ()
    }
  }
  result
}

///|
fn[N : Hash + Eq, E] strong_connect(
  adj : Map[N, Array[Edge[N, E]]],
  node : N,
  index : Ref[Int32],
  indexes : Map[N, Int32],
  lowlinks : Map[N, Int32],
  stack : Array[N],
  on_stack : Set[N],
  components : Array[Set[N]],
) -> Unit {
  indexes[node] = index.val
  lowlinks[node] = index.val
  index.val = index.val + 1
  stack.push(node)
  on_stack.insert(node)
  for edge in adjacent_edges(adj, node) {
    let succ = edge.dst
    if !indexes.contains(succ) {
      strong_connect(
        adj, succ, index, indexes, lowlinks, stack, on_stack, components,
      )
      lowlinks[node] = Int32::min(lowlinks[node], lowlinks[succ])
    } else if on_stack.contains(succ) {
      lowlinks[node] = Int32::min(lowlinks[node], indexes[succ])
    }
  }
  if lowlinks[node] == indexes[node] {
    let component : Set[N] = Set([])
    let mut done = false
    while !done {
      match stack.pop() {
        Some(item) => {
          on_stack.remove(item)
          component.insert(item)
          if item == node {
            done = true
          }
        }
        None => done = true
      }
    }
    components.push(component)
  }
}

///|
pub fn[N : Hash + Eq, E] Graph::strong_components(
  self : Graph[N, E],
) -> Array[Set[N]] {
  let index = Ref::Ref(0)
  let indexes : Map[N, Int32] = Map([])
  let lowlinks : Map[N, Int32] = Map([])
  let stack : Array[N] = []
  let on_stack : Set[N] = Set([])
  let components : Array[Set[N]] = []
  let adj = self.adjacency(false)
  for node in self.nodes {
    if !indexes.contains(node) {
      strong_connect(
        adj, node, index, indexes, lowlinks, stack, on_stack, components,
      )
    }
  }
  components
}

///|
pub fn[N : Hash + Eq, E] Graph::strong_component_partition(
  self : Graph[N, E],
) -> Partition[N] {
  let roots : Array[N] = []
  let groups : Array[Set[N]] = []
  for component in self.strong_components() {
    match component.iter().next() {
      Some(root) => {
        roots.push(root)
        groups.push(component.copy())
      }
      None => ()
    }
  }
  { roots_value: roots, groups_value: groups, }
}

///|
pub fn[N : Hash + Eq, E] Graph::dominators(
  self : Graph[N, E],
  entry : N,
  rev~ : Bool = false,
) -> Map[N, Set[N]] {
  let all_nodes : Set[N] = Set::from_array(self.nodes)
  let reachable = self.reachable(entry, rev~)
  let doms : Map[N, Set[N]] = Map([])
  for node in self.nodes {
    if node == entry {
      doms[node] = Set::from_array([node])
    } else if reachable.contains(node) {
      doms[node] = all_nodes.copy()
    } else {
      doms[node] = Set::from_array([node])
    }
  }
  // predecessors (successors with `rev`)
  let adj = self.adjacency(!rev)
  let mut changed = true
  while changed {
    changed = false
    for node in self.nodes {
      if node != entry && reachable.contains(node) {
        let adjacent = adjacent_nodes(adj, node, !rev)
        let preds = adjacent.filter(pred => reachable.contains(pred))
        let mut next : Set[N]? = None
        for pred in preds {
          match doms.get(pred) {
            Some(pred_dom) =>
              next = match next {
                Some(acc) => Some(acc.intersection(pred_dom))
                None => Some(pred_dom.copy())
              }
            None => ()
          }
        }
        let candidate = match next {
          Some(set) => {
            set.insert(node)
            set
          }
          None => Set::from_array([node])
        }
        match doms.get(node) {
          Some(old) if old == candidate => ()
          _ => {
            doms[node] = candidate
            changed = true
          }
        }
      }
    }
  }
  doms
}

///|
fn[N : Hash + Eq] immediate_dominator_of(doms : Map[N, Set[N]], node : N) -> N? {
  match doms.get(node) {
    Some(dominators) => {
      let strict = dominators.copy()
      strict.remove(node)
      for candidate in strict {
        match doms.get(candidate) {
          Some(candidate_doms) => {
            let mut dominated_by_all = true
            for other in strict {
              if other != candidate && !candidate_doms.contains(other) {
                dominated_by_all = false
              }
            }
            if dominated_by_all {
              return Some(candidate)
            }
          }
          None => ()
        }
      }
      None
    }
    None => None
  }
}

///|
pub fn[N : Hash + Eq, E] Graph::immediate_dominators(
  self : Graph[N, E],
  entry : N,
  rev~ : Bool = false,
) -> Map[N, N] {
  let doms = self.dominators(entry, rev~)
  let reachable = self.reachable(entry, rev~)
  let idoms : Map[N, N] = Map([])
  for node in self.nodes {
    if node != entry && reachable.contains(node) {
      match immediate_dominator_of(doms, node) {
        Some(idom) => idoms[node] = idom
        None => ()
      }
    }
  }
  idoms
}

///|
pub fn[N : Hash + Eq, E] Graph::dominance_frontiers(
  self : Graph[N, E],
  entry : N,
  rev~ : Bool = false,
) -> Map[N, Set[N]] {
  let reachable = self.reachable(entry, rev~)
  let idoms = self.immediate_dominators(entry, rev~)
  let frontiers : Map[N, Set[N]] = Map([])
  for node in self.nodes {
    frontiers[node] = Set([])
  }
  // predecessors (successors with `rev`)
  let adj = self.adjacency(!rev)
  for node in self.nodes {
    let adjacent = adjacent_nodes(adj, node, !rev)
    let preds = adjacent.filter(pred => reachable.contains(pred))
    if reachable.contains(node) && preds.length() >= 2 {
      match idoms.get(node) {
        Some(stop) =>
          for pred in preds {
            let mut runner = pred
            while runner != stop {
              let frontier = match frontiers.get(runner) {
                Some(set) => set
                None => Set([])
              }
              frontier.insert(node)
              frontiers[runner] = frontier
              match idoms.get(runner) {
                Some(next) => runner = next
                None => break
              }
            }
          }
        None => ()
      }
    }
  }
  frontiers
}

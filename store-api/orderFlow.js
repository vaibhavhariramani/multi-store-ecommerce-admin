// Which status an order may move to from each status.
const NEXT = {
  placed: ["confirmed", "cancelled"],
  confirmed: ["preparing", "cancelled"],
  preparing: ["ready_for_pickup", "cancelled"],
  ready_for_pickup: ["picked_up", "cancelled"],
  rider_assigned: ["picked_up", "cancelled"],
  picked_up: ["out_for_delivery", "delivered"],
  out_for_delivery: ["delivered"],
};

// Spellings written by earlier versions of the apps.
const LEGACY = {
  "Order Placed": "placed",
  "Order Accepted": "confirmed",
  "Order PickedUp": "picked_up",
  "Order Completed": "delivered",
};

const normalize = (status) => LEGACY[status] || status || "placed";
const canMove = (from, to) => (NEXT[from] || []).includes(to);

module.exports = { normalize, canMove };

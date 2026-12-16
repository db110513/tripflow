const express = require('express');
const router = express.Router();
const {
  getAllTrips,
  getMyTrips,
  getTripById,
  createTrip,
  chooseTrip,
  updateTrip,
  deleteTrip,
} = require('../controllers/tripController');
const { protect, adminOnly } = require('../middleware/authMiddleware');

router.get('/', getAllTrips);
router.get('/mine', protect, getMyTrips);
router.get('/:id', getTripById);

router.post('/', protect, adminOnly, createTrip);
router.post('/:id/choose', protect, chooseTrip);

router.put('/:id', protect, updateTrip);
router.delete('/:id', protect, deleteTrip);

module.exports = router;

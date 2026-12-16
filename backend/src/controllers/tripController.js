const mongoose = require('mongoose');
const Trip = require('../models/Trip');

const isValidId = (id) => mongoose.Types.ObjectId.isValid(id);

// Add your Trip model's date field name(s) here, e.g. 'startDate', 'endDate'
const DATE_FIELDS = ['startDate', 'endDate'];

const TRIP_FIELDS = [
  'title',
  'destination',
  'description',
  'price',
  'durationDays',
  'imageUrl',
  ...DATE_FIELDS,
];

const getUserId = (req) => req.user && (req.user._id || req.user.id);

const pickPayload = (body = {}, allowedFields = TRIP_FIELDS) => {
  const payload = {};

  for (const field of allowedFields) {
    if (body[field] !== undefined) {
      payload[field] = body[field];
    }
  }

  return payload;
};

// 1. READ: Get all available trips (Public)
const getAllTrips = async (req, res) => {
  try {
    const trips = await Trip.find().sort({ createdAt: -1 });
    return res.status(200).json({
      count: trips.length,
      trips,
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// 2. READ: Get trips chosen by the logged-in user
const getMyTrips = async (req, res) => {
  try {
    const userId = getUserId(req);
    if (!userId) {
      return res.status(401).json({ message: 'User not authenticated' });
    }

    const trips = await Trip.find({ chosenBy: userId }).sort({ createdAt: -1 });
    return res.status(200).json({
      count: trips.length,
      trips,
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// 3. READ: Get a single trip by ID (Public)
const getTripById = async (req, res) => {
  try {
    if (!isValidId(req.params.id)) {
      return res.status(400).json({ message: 'Invalid trip ID format' });
    }

    const trip = await Trip.findById(req.params.id);
    if (!trip) {
      return res.status(404).json({ message: 'Trip not found' });
    }

    return res.status(200).json({ trip });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// 4. CREATE: Add a new trip (Admin only)
const createTrip = async (req, res) => {
  try {
    const payload = pickPayload(req.body, TRIP_FIELDS);
    const { title, destination, price, durationDays } = payload;

    if (!title || !destination || price === undefined || durationDays === undefined) {
      return res.status(400).json({
        message: 'Title, destination, price, and durationDays are required',
      });
    }

    const trip = await Trip.create(payload);

    return res.status(201).json({
      message: 'Trip created successfully',
      trip,
    });
  } catch (error) {
    if (error.name === 'ValidationError') {
      return res.status(400).json({ message: error.message });
    }
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// 5. ACTION: Associate / disassociate a trip with the logged-in user
const chooseTrip = async (req, res) => {
  try {
    if (!isValidId(req.params.id)) {
      return res.status(400).json({ message: 'Invalid trip ID format' });
    }

    const userId = getUserId(req);
    if (!userId) {
      return res.status(401).json({ message: 'User not authenticated' });
    }

    const trip = await Trip.findById(req.params.id);
    if (!trip) {
      return res.status(404).json({ message: 'Trip not found' });
    }

    const alreadyChosen = trip.chosenBy.some(
      (id) => id.toString() === userId.toString()
    );

    const updatedTrip = await Trip.findByIdAndUpdate(
      req.params.id,
      alreadyChosen
        ? { $pull: { chosenBy: userId } }
        : { $addToSet: { chosenBy: userId } },
      { new: true }
    );

    return res.status(200).json({
      message: alreadyChosen
        ? 'Trip removed from your chosen trips'
        : 'Trip added to your chosen trips',
      chosen: !alreadyChosen,
      trip: updatedTrip,
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// 6. UPDATE: Modify an existing trip (Any logged-in user; non-admins restricted to date fields)
const updateTrip = async (req, res) => {
  try {
    if (!isValidId(req.params.id)) {
      return res.status(400).json({ message: 'Invalid trip ID format' });
    }

    const allowedForUser =
      req.user && req.user.role === 'admin' ? TRIP_FIELDS : DATE_FIELDS;
    const updates = pickPayload(req.body, allowedForUser);

    if (Object.keys(updates).length === 0) {
      return res.status(400).json({
        message:
          req.user && req.user.role === 'admin'
            ? 'No valid trip fields provided for update'
            : `No valid date fields (${DATE_FIELDS.join(', ')}) provided for update`,
      });
    }

    const trip = await Trip.findByIdAndUpdate(req.params.id, updates, {
      new: true,
      runValidators: true,
    });

    if (!trip) {
      return res.status(404).json({ message: 'Trip not found' });
    }

    return res.status(200).json({
      message: 'Trip updated successfully',
      trip,
    });
  } catch (error) {
    if (error.name === 'ValidationError' || error.name === 'CastError') {
      return res.status(400).json({ message: error.message });
    }
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

// 7. DELETE: Remove a trip (Any logged-in user)
const deleteTrip = async (req, res) => {
  try {
    if (!isValidId(req.params.id)) {
      return res.status(400).json({ message: 'Invalid trip ID format' });
    }

    const trip = await Trip.findByIdAndDelete(req.params.id);
    if (!trip) {
      return res.status(404).json({ message: 'Trip not found' });
    }

    return res.status(200).json({
      message: 'Trip deleted successfully',
      deletedTripId: trip._id,
    });
  } catch (error) {
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

module.exports = {
  getAllTrips,
  getMyTrips,
  getTripById,
  createTrip,
  chooseTrip,
  updateTrip,
  deleteTrip,
};
const express = require("express");
const router = express.Router();
const locationController = require("../controllers/location.controller");

router.get("/locations", locationController.getAll);
router.get("/locations/:id/cars", locationController.getCars);
router.post("/locations", locationController.create);
router.put("/locations/:id", locationController.update);
router.delete("/locations/:id", locationController.delete);
router.get("/users/:id/cars", locationController.getUserCars);

// ЛАБ 5
router.post("/lab5/brands", locationController.createBrand);
router.post("/lab5/models", locationController.createModelByNames);
router.post("/lab5/brands/generate", locationController.generateTestBrands);
router.get("/lab5/max-rate", locationController.getMaxRate);
router.post("/lab5/split-cars", locationController.splitCars);

module.exports = router;

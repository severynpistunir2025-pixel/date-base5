const dynamicDao = require("../dao/dynamic.dao");

class DynamicService {
  async getAll(tableName) {
    return await dynamicDao.findAll(tableName);
  }

  async getById(tableName, id) {
    const item = await dynamicDao.findById(tableName, id);
    if (!item) throw new Error("Запис не знайдено");
    return item;
  }

  async create(tableName, data) {
    const newId = await dynamicDao.create(tableName, data);
    return { id: newId, ...data };
  }

  async update(tableName, id, data) {
    const affected = await dynamicDao.update(tableName, id, data);
    if (affected === 0) throw new Error("Запис не знайдено");
    return { id, ...data };
  }

  async delete(tableName, id) {
    const affected = await dynamicDao.delete(tableName, id);
    if (affected === 0) throw new Error("Запис не знайдено");
    return { message: "Запис успішно видалено" };
  }
}

module.exports = new DynamicService();

#include "saves_handler.hpp"

#define TARG_VAL_NUM 8

void target_values::save_target_values(std::vector<uint8_t>& params){
    Logger::get_instance()->log_out("Writing target values...", MsgType::INFO);

    char* saves_path = std::getenv("TARGET_VALUES_PATH");
    if (saves_path == nullptr){
        Logger::get_instance()->log_out("Path resolved as nullptr", MsgType::ERROR);
        return;
    }

    std::fstream saves_file(saves_path, std::ios::binary | std::ios::out | std::ios::trunc);
    if (!saves_file){
        std::string error_msg = "Failed to open save file; Path: ";
        error_msg += std::string(saves_path);

        Logger::get_instance()->log_out(error_msg, MsgType::ERROR);
        return;
    }

    saves_file.write(reinterpret_cast<char*>(params.data()), TARG_VAL_NUM);
    saves_file.close();
}

uint8_t target_values::read_target_values(std::vector<uint8_t>& out){
    Logger::get_instance()->log_out("Reading target values...", MsgType::INFO);

    char* saves_path = std::getenv("TARGET_VALUES_PATH");
    if (saves_path == nullptr){
        Logger::get_instance()->log_out("Path resolved as nullptr", MsgType::ERROR);
        return FAILED_TO_OPEN;
    }

    std::fstream saves_file(saves_path, std::ios::binary | std::ios::in);
    if (!saves_file){
        std::string error_msg = "Failed to open save file; Path: ";
        error_msg += std::string(saves_path);

        Logger::get_instance()->log_out(error_msg, MsgType::ERROR);
        return FAILED_TO_OPEN;
    }

    out.resize(TARG_VAL_NUM);
    saves_file.read(reinterpret_cast<char*>(out.data()), TARG_VAL_NUM);

    if (saves_file.gcount() != static_cast<std::streamsize>(TARG_VAL_NUM)){
        std::string error_msg = "Invalid data size; stored: ";
        error_msg += std::to_string(saves_file.gcount());

        saves_file.clear();

        Logger::get_instance()->log_out(error_msg, MsgType::WARNING);
        saves_file.close();
        return INVALID_SIZE;
    }

    saves_file.close();

    return 0;
}
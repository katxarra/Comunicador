package com.katxarra.comunicador

import android.content.Context
import androidx.room.Dao
import androidx.room.Database
import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.Insert
import androidx.room.PrimaryKey
import androidx.room.Query
import androidx.room.Relation
import androidx.room.Transaction
import androidx.room.RoomDatabase

@Entity(tableName = "boards")
data class BoardEntity(
    @PrimaryKey val id: String,
    val title: String,
    val parentBoardId: String?,
    val position: Int
)

@Entity(
    tableName = "buttons",
    primaryKeys = ["boardId", "id"],
    foreignKeys = [
        ForeignKey(
            entity = BoardEntity::class,
            parentColumns = ["id"],
            childColumns = ["boardId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("boardId")]
)
data class ButtonEntity(
    val boardId: String,
    val id: String,
    val label: String,
    val speech: String,
    val icon: String,
    val visualType: String,
    val visualRef: String?,
    val targetBoardId: String?,
    val position: Int
)

data class BoardWithButtons(
    @androidx.room.Embedded val board: BoardEntity,
    @Relation(parentColumn = "id", entityColumn = "boardId")
    val buttons: List<ButtonEntity>
)

@Dao
interface BoardDao {
    @Transaction
    @Query("SELECT * FROM boards ORDER BY position ASC")
    suspend fun getBoardsWithButtons(): List<BoardWithButtons>

    @Insert
    suspend fun insertBoards(boards: List<BoardEntity>)

    @Insert
    suspend fun insertButtons(buttons: List<ButtonEntity>)

    @Query("DELETE FROM buttons")
    suspend fun deleteButtons()

    @Query("DELETE FROM boards")
    suspend fun deleteBoards()
}

@Database(
    entities = [BoardEntity::class, ButtonEntity::class],
    version = 1,
    exportSchema = false
)
abstract class BoardDatabase : RoomDatabase() {
    abstract fun boardDao(): BoardDao

    companion object {
        @Volatile
        private var INSTANCE: BoardDatabase? = null

        fun getInstance(context: Context): BoardDatabase =
            INSTANCE ?: synchronized(this) {
                INSTANCE ?: androidx.room.Room.databaseBuilder(
                    context.applicationContext,
                    BoardDatabase::class.java,
                    "comunicador-boards.db"
                ).build().also { INSTANCE = it }
            }
    }
}
